#!/bin/bash
KEY="q5key"
REGION="us-east-1"
AMI="ami-0c02fb55956c7d316"
INSTANCE_TYPE="t3.micro"
echo "Creating EC2 instance..."
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id $AMI \
    --instance-type $INSTANCE_TYPE \
    --key-name $KEY \
    --security-group-ids default \
    --region $REGION \
    --query 'Instances[0].InstanceId' \
    --output text)
echo "Instance ID: $INSTANCE_ID"
aws ec2 wait instance-running \
    --instance-ids $INSTANCE_ID \
    --region $REGION
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids $INSTANCE_ID \
    --region $REGION \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)
echo "Public IP: $PUBLIC_IP"
