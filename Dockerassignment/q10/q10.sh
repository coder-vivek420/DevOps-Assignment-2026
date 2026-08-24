#!/bin/bash

# ==========================================
# Q10 - To-Do App + Persistent Volume
# ==========================================

REGION="us-east-1"

# Existing VPC from Q7
VPC_ID="vpc-03c55933585da6c19"

# Existing public subnets from Q7
SUBNET_APP="subnet-03d12a051201074e1"
SUBNET_STORAGE="subnet-03eabd4cd170fe70b"

# Ubuntu 24.04 AMI
AMI_ID="ami-052355af2a014bd2c"

# Existing key pair
KEY_NAME="mykey"

INSTANCE_TYPE="t3.micro"

echo "=========================================="
echo "        Q10 STARTING"
echo "=========================================="

echo ""
echo "VPC              : $VPC_ID"
echo "App Subnet       : $SUBNET_APP"
echo "Storage Subnet   : $SUBNET_STORAGE"
echo "AMI              : $AMI_ID"
echo "Key Pair         : $KEY_NAME"

# ==========================================
# 1. Enable Public IP on both subnets
# ==========================================

echo ""
echo "===== Enabling Public IP ====="

aws ec2 modify-subnet-attribute \
  --subnet-id "$SUBNET_APP" \
  --map-public-ip-on-launch \
  --region "$REGION"

aws ec2 modify-subnet-attribute \
  --subnet-id "$SUBNET_STORAGE" \
  --map-public-ip-on-launch \
  --region "$REGION"

echo "Public IP enabled on both subnets."


# ==========================================
# 2. Create Q10 Security Group
# ==========================================

echo ""
echo "===== Creating Security Group ====="

SG_ID=$(aws ec2 create-security-group \
  --group-name q10-sg \
  --description "Q10 ToDo App and Storage Security Group" \
  --vpc-id "$VPC_ID" \
  --region "$REGION" \
  --query 'GroupId' \
  --output text)

echo "Security Group: $SG_ID"


# ==========================================
# 3. Get current public IP
# ==========================================

MY_IP=$(curl -s https://checkip.amazonaws.com)

echo ""
echo "Your Public IP: $MY_IP"


# ==========================================
# 4. SSH from your computer
# ==========================================

echo ""
echo "===== Allowing SSH ====="

aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 22 \
  --cidr "${MY_IP}/32" \
  --region "$REGION"


# ==========================================
# 5. HTTP for To-Do App
# ==========================================

echo ""
echo "===== Allowing HTTP ====="

aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr "0.0.0.0/0" \
  --region "$REGION"


# ==========================================
# 6. NFS between the two instances
# ==========================================

echo ""
echo "===== Allowing NFS ====="

aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 2049 \
  --cidr "10.5.0.0/16" \
  --region "$REGION"


# ==========================================
# 7. Create To-Do App user-data
# ==========================================

cat > app-user-data.sh <<'EOF'
#!/bin/bash

apt-get update -y
apt-get install -y docker.io nfs-common

systemctl enable docker
systemctl start docker

mkdir -p /mnt/todo-data

# Wait for Storage Server IP
while [ ! -f /tmp/storage-ip ]; do
    sleep 5
done

STORAGE_IP=$(cat /tmp/storage-ip)

# Mount persistent storage
mount "${STORAGE_IP}:/srv/todo-data" /mnt/todo-data

# Create a simple persistent To-Do application
mkdir -p /opt/todo-app

cat > /opt/todo-app/app.py <<'PYEOF'
from flask import Flask, request, redirect

app = Flask(__name__)

DATA_FILE = "/data/todos.txt"

def get_todos():
    try:
        with open(DATA_FILE, "r") as f:
            return [x.strip() for x in f.readlines() if x.strip()]
    except:
        return []

@app.route("/", methods=["GET", "POST"])
def home():

    if request.method == "POST":
        todo = request.form.get("todo")

        if todo:
            with open(DATA_FILE, "a") as f:
                f.write(todo + "\n")

        return redirect("/")

    todos = get_todos()

    html = """
    <!DOCTYPE html>
    <html>
    <head>
        <title>To-Do App</title>
        <style>
            body {
                font-family: Arial;
                margin: 50px;
            }
            input {
                padding: 10px;
                width: 300px;
            }
            button {
                padding: 10px;
            }
        </style>
    </head>
    <body>

        <h1>To-Do Application</h1>

        <form method="POST">
            <input name="todo" placeholder="Enter a task">
            <button type="submit">Add Task</button>
        </form>

        <h2>Tasks</h2>

        <ul>
    """

    for todo in todos:
        html += "<li>" + todo + "</li>"

    html += """
        </ul>

        <p>Data is stored on persistent storage.</p>

    </body>
    </html>
    """

    return html

app.run(host="0.0.0.0", port=80)
PYEOF


cat > /opt/todo-app/Dockerfile <<'DOCKERFILE'
FROM python:3.12-slim

WORKDIR /app

RUN pip install flask

COPY app.py .

EXPOSE 80

CMD ["python", "app.py"]
DOCKERFILE


# Build Docker image
cd /opt/todo-app

docker build -t q10-todo-app .

# Run container with persistent storage
docker run -d \
  --name todo-app \
  -p 80:80 \
  -v /mnt/todo-data:/data \
  q10-todo-app
EOF


# ==========================================
# 8. Create Storage user-data
# ==========================================

cat > storage-user-data.sh <<'EOF'
#!/bin/bash

apt-get update -y

apt-get install -y nfs-kernel-server

systemctl enable nfs-kernel-server
systemctl start nfs-kernel-server

mkdir -p /srv/todo-data

# Find the attached non-root disk
DATA_DISK=$(lsblk -dpno NAME,TYPE | awk '$2=="disk" {print $1}' | grep -v "/dev/nvme0n1" | head -1)

# Wait for disk
while [ -z "$DATA_DISK" ]; do
    sleep 5
    DATA_DISK=$(lsblk -dpno NAME,TYPE | awk '$2=="disk" {print $1}' | grep -v "/dev/nvme0n1" | head -1)
done

# Format only if it has no filesystem
if ! blkid "$DATA_DISK" >/dev/null 2>&1; then
    mkfs.ext4 -F "$DATA_DISK"
fi

# Mount disk
mount "$DATA_DISK" /srv/todo-data

# Persistent mount
UUID=$(blkid -s UUID -o value "$DATA_DISK")

if ! grep -q "$UUID" /etc/fstab; then
    echo "UUID=$UUID /srv/todo-data ext4 defaults,nofail 0 2" >> /etc/fstab
fi

# Allow NFS access from the VPC
echo "/srv/todo-data 10.5.0.0/16(rw,sync,no_subtree_check,no_root_squash)" \
    > /etc/exports

exportfs -ra

systemctl restart nfs-kernel-server

# Marker showing storage setup is complete
touch /tmp/storage-ready
EOF


# ==========================================
# 9. Launch Storage Instance
# ==========================================

echo ""
echo "=========================================="
echo "Launching Storage Instance"
echo "=========================================="

STORAGE_INSTANCE_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --subnet-id "$SUBNET_STORAGE" \
  --block-device-mappings \
  '[{"DeviceName":"/dev/sdf","Ebs":{"VolumeSize":10,"VolumeType":"gp3","DeleteOnTermination":false}}]' \
  --user-data file://storage-user-data.sh \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' \
  --output text)

echo "Storage Instance: $STORAGE_INSTANCE_ID"


# ==========================================
# 10. Tag Storage Instance
# ==========================================

aws ec2 create-tags \
  --resources "$STORAGE_INSTANCE_ID" \
  --tags Key=Name,Value=Q10-Storage \
  --region "$REGION"


# ==========================================
# 11. Wait for Storage Instance
# ==========================================

echo ""
echo "Waiting for Storage Instance..."

aws ec2 wait instance-running \
  --instance-ids "$STORAGE_INSTANCE_ID" \
  --region "$REGION"

echo "Storage Instance is running."


# ==========================================
# 12. Get Storage Private IP
# ==========================================

STORAGE_PRIVATE_IP=$(aws ec2 describe-instances \
  --instance-ids "$STORAGE_INSTANCE_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' \
  --output text)

STORAGE_PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids "$STORAGE_INSTANCE_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo ""
echo "Storage Private IP: $STORAGE_PRIVATE_IP"
echo "Storage Public IP : $STORAGE_PUBLIC_IP"


# ==========================================
# 13. Wait for NFS setup
# ==========================================

echo ""
echo "Waiting for Storage/NFS setup..."

sleep 60


# ==========================================
# 14. Create To-Do App user-data again
#     with Storage IP included
# ==========================================

sed -i "s|STORAGE_IP=.*|STORAGE_IP=\"$STORAGE_PRIVATE_IP\"|" app-user-data.sh

# ==========================================
# 15. Launch To-Do App Instance
# ==========================================

echo ""
echo "=========================================="
echo "Launching To-Do App Instance"
echo "=========================================="

APP_INSTANCE_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --subnet-id "$SUBNET_APP" \
  --user-data file://app-user-data.sh \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' \
  --output text)

echo "To-Do App Instance: $APP_INSTANCE_ID"


# ==========================================
# 16. Tag To-Do App Instance
# ==========================================

aws ec2 create-tags \
  --resources "$APP_INSTANCE_ID" \
  --tags Key=Name,Value=Q10-ToDo-App \
  --region "$REGION"


# ==========================================
# 17. Wait for App Instance
# ==========================================

echo ""
echo "Waiting for To-Do App Instance..."

aws ec2 wait instance-running \
  --instance-ids "$APP_INSTANCE_ID" \
  --region "$REGION"


# ==========================================
# 18. Get App Public IP
# ==========================================

APP_PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids "$APP_INSTANCE_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

APP_PRIVATE_IP=$(aws ec2 describe-instances \
  --instance-ids "$APP_INSTANCE_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' \
  --output text)


# ==========================================
# 19. Get EBS Volume ID
# ==========================================

VOLUME_ID=$(aws ec2 describe-instances \
  --instance-ids "$STORAGE_INSTANCE_ID" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].BlockDeviceMappings[?DeviceName==`/dev/sdf`].Ebs.VolumeId' \
  --output text)


# ==========================================
# 20. Final Output
# ==========================================

echo ""
echo ""
echo "=========================================="
echo "             Q10 COMPLETE"
echo "=========================================="

echo ""
echo "VPC:"
echo "$VPC_ID"

echo ""
echo "To-Do App Instance:"
echo "$APP_INSTANCE_ID"

echo "To-Do App Private IP:"
echo "$APP_PRIVATE_IP"

echo "To-Do App Public IP:"
echo "$APP_PUBLIC_IP"

echo ""
echo "Storage Instance:"
echo "$STORAGE_INSTANCE_ID"

echo "Storage Private IP:"
echo "$STORAGE_PRIVATE_IP"

echo "Storage Public IP:"
echo "$STORAGE_PUBLIC_IP"

echo ""
echo "Persistent EBS Volume:"
echo "$VOLUME_ID"

echo ""
echo "To-Do App URL:"
echo "http://$APP_PUBLIC_IP"

echo ""
echo "Security Group:"
echo "$SG_ID"

echo ""
echo "=========================================="
