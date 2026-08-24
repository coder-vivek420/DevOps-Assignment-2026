#!/bin/bash
set -e
source vars.env
echo "Creating Security Group..."
SG_ID=$(aws ec2 create-security-group \
--group-name q5-web-sg \
--description "Q5 Web Server" \
--vpc-id $VPC_ID \
--query 'GroupId' \
--output text)
echo "Security Group ID: $SG_ID"
aws ec2 authorize-security-group-ingress \
--group-id $SG_ID \
--protocol tcp \
--port 80 \
--cidr 0.0.0.0/0
echo "WEB_SG=$SG_ID" >> vars.env
USER_DATA=$(cat <<EOF
#!/bin/bash
apt update -y
apt install -y nginx
systemctl start nginx
systemctl enable nginx
echo "Q5 Working" > /var/www/html/index.html
EOF
)
echo "Launching t3.micro..."
INSTANCE_ID=$(aws ec2 run-instances \
--image-id ami-053b0d53c279acc90 \
--instance-type t3.micro \
--subnet-id $PUBLIC_SUBNET \
--security-group-ids $SG_ID \
--associate-public-ip-address \
--user-data "$USER_DATA" \
--query 'Instances[0].InstanceId' \
--output text)
echo "INSTANCE_ID=$INSTANCE_ID" >> vars.env
echo "Instance ID: $INSTANCE_ID"
aws ec2 wait instance-running --instance-ids $INSTANCE_ID
PUBLIC_IP=$(aws ec2 describe-instances \
--instance-ids $INSTANCE_ID \
--query 'Reservations[0].Instances[0].PublicIpAddress' \
--output text)
echo "PUBLIC_IP=$PUBLIC_IP" >> vars.env
echo ""
echo "EC2 Details:"
aws ec2 describe-instances \
--instance-ids $INSTANCE_ID \
--query 'Reservations[0].Instances[0].[InstanceId,InstanceType,State.Name,PublicIpAddress,SubnetId]' \
--output table
echo ""
echo "Testing HTTP..."
sleep 20
curl -I http://$PUBLIC_IP
