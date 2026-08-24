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
