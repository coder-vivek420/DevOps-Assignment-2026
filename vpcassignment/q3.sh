#!/bin/bash
source vars.env
echo "Creating Internet Gateway..."
IGW_ID=$(aws ec2 create-internet-gateway \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

echo "Attaching IGW to VPC..."
aws ec2 attach-internet-gateway \
    --internet-gateway-id "$IGW_ID" \
    --vpc-id "$VPC_ID"
echo "IGW_ID=$IGW_ID" >> vars.env
echo "Done"

