#!/bin/bash
KEY_FILE="/home/rasmi-ranjan-rout/Documents/assignments/Dockerassignment/q5/q5key.pem"
PUBLIC_IP="44.211.188.50"
ssh -t -o StrictHostKeyChecking=no -i "$KEY_FILE" ec2-user@$PUBLIC_IP \
"sudo docker login"
ssh -o StrictHostKeyChecking=no -i "$KEY_FILE" ec2-user@$PUBLIC_IP \
"sudo docker push userrasmi07/getting-started:latest"
