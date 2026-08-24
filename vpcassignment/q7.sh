#!/bin/bash
set -e
source vars.env
REGION="us-east-1"
KEY="mykey"
PRIVATE_SUBNET=$(aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
            "Name=cidr-block,Values=10.0.2.0/24" \
  --region "$REGION" \
  --query "Subnets[0].SubnetId" \
  --output text)
PRIVATE_SG=$(aws ec2 create-security-group \
  --group-name q7-private-sg \
  --description "SSH from Bastion only" \
  --vpc-id "$VPC_ID" \
  --region "$REGION" \
  --query "GroupId" \
  --output text)
aws ec2 authorize-security-group-ingress \
  --group-id "$PRIVATE_SG" \
  --protocol tcp \
  --port 22 \
  --source-group "$WEB_SG" \
  --region "$REGION"
AMI=$(aws ec2 describe-images \
  --owners 099720109477 \
  --filters \
    "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
    "Name=state,Values=available" \
  --region "$REGION" \
  --query "Images | sort_by(@,&CreationDate)[-1].ImageId" \
  --output text)
PRIVATE_INSTANCE=$(aws ec2 run-instances \
  --image-id "$AMI" \
  --instance-type t3.micro \
  --subnet-id "$PRIVATE_SUBNET" \
  --security-group-ids "$PRIVATE_SG" \
  --key-name "$KEY" \
  --no-associate-public-ip-address \
  --region "$REGION" \
  --query "Instances[0].InstanceId" \
  --output text)
aws ec2 create-tags \
  --resources "$PRIVATE_INSTANCE" \
  --tags Key=Name,Value=q7-private-server \
  --region "$REGION"
echo "PRIVATE_INSTANCE=$PRIVATE_INSTANCE" >> vars.env
echo "Q7_SG=$PRIVATE_SG" >> vars.env
aws ec2 wait instance-running \
  --instance-ids "$PRIVATE_INSTANCE" \
  --region "$REGION"
aws ec2 describe-instances \
  --instance-ids "$PRIVATE_INSTANCE" \
  --region "$REGION" \
  --query "Reservations[0].Instances[0].[Tags[?Key=='Name'].Value|[0],InstanceId,InstanceType,State.Name,PrivateIpAddress,PublicIpAddress]" \
  --output table
