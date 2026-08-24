#!/bin/bash
KEY_FILE="/home/rasmi-ranjan-rout/Documents/assignments/Dockerassignment/q5/q5key.pem"
PUBLIC_IP="44.211.188.50"
ssh -o StrictHostKeyChecking=no -i "$KEY_FILE" ec2-user@$PUBLIC_IP << 'EOF'
sudo docker pull docker/getting-started
sudo docker run -d \
    -p 80:80 \
    --name getting-started \
    docker/getting-started
sudo docker commit \
    getting-started \
    userrasmi07/getting-started:latest
sudo docker images
EOF
