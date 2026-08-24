#!/bin/bash

set -e

REGION="us-east-1"

VPC_ID="vpc-05a75e665deb38a32"
SUBNET_ID="subnet-06510d7800e657c7a"
SECURITY_GROUP_ID="sg-0f7d35fce702fe850"

KEY_NAME="q4-key"
KEY_FILE="$HOME/.ssh/q4-key.pem"

ROLE_NAME="Q4-EC2-S3-Role"
PROFILE_NAME="Q4-EC2-S3-Profile"

AMI_ID=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners amazon \
    --filters \
    "Name=name,Values=al2023-ami-2023*-x86_64" \
    "Name=state,Values=available" \
    --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
    --output text)

aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document '{
        "Version":"2012-10-17",
        "Statement":[{
            "Effect":"Allow",
            "Principal":{"Service":"ec2.amazonaws.com"},
            "Action":"sts:AssumeRole"
        }]
    }'

aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3FullAccess

aws iam create-instance-profile \
    --instance-profile-name "$PROFILE_NAME"

aws iam add-role-to-instance-profile \
    --instance-profile-name "$PROFILE_NAME" \
    --role-name "$ROLE_NAME"

mkdir -p "$HOME/.ssh"

aws ec2 create-key-pair \
    --region "$REGION" \
    --key-name "$KEY_NAME" \
    --query 'KeyMaterial' \
    --output text > "$KEY_FILE"

chmod 400 "$KEY_FILE"

sleep 10

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI_ID" \
    --instance-type t3.micro \
    --key-name "$KEY_NAME" \
    --security-group-ids "$SECURITY_GROUP_ID" \
    --subnet-id "$SUBNET_ID" \
    --associate-public-ip-address \
    --iam-instance-profile Name="$PROFILE_NAME" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID"

PUBLIC_DNS=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicDnsName' \
    --output text)

echo "Public DNS: $PUBLIC_DNS"

sleep 30

scp -i "$KEY_FILE" \
    -o StrictHostKeyChecking=no \
    remote_s3.sh \
    ec2-user@"$PUBLIC_DNS":/home/ec2-user/remote_s3.sh

ssh -i "$KEY_FILE" \
    -o StrictHostKeyChecking=no \
    ec2-user@"$PUBLIC_DNS" \
    "chmod +x /home/ec2-user/remote_s3.sh && /home/ec2-user/remote_s3.sh"
