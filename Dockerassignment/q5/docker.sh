#!/bin/bash
KEY_FILE="/home/rasmi-ranjan-rout/Documents/assignments/Dockerassignment/q5/q5key.pem"
PUBLIC_IP="44.211.188.50"
ssh -o StrictHostKeyChecking=no -i "$KEY_FILE" ec2-user@$PUBLIC_IP << 'EOF'
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo docker --version
EOF
