#!/bin/bash

REGION="us-east-1"
AMI_ID="ami-06e78a71af43ef21a"
SUBNET_ID="subnet-06510d7800e657c7a"

echo "Creating first instance..."

OLD_INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI_ID" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET_ID" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Old Instance ID: $OLD_INSTANCE_ID"

echo "Creating EBS volume..."

AZ=$(aws ec2 describe-subnets \
    --region "$REGION" \
    --subnet-ids "$SUBNET_ID" \
    --query 'Subnets[0].AvailabilityZone' \
    --output text)

VOLUME_ID=$(aws ec2 create-volume \
    --region "$REGION" \
    --availability-zone "$AZ" \
    --size 8 \
    --volume-type gp3 \
    --query 'VolumeId' \
    --output text)

echo "EBS Volume ID: $VOLUME_ID"

aws ec2 wait volume-available \
    --region "$REGION" \
    --volume-ids "$VOLUME_ID"

echo "Terminating old instance..."

aws ec2 terminate-instances \
    --region "$REGION" \
    --instance-ids "$OLD_INSTANCE_ID"

aws ec2 wait instance-terminated \
    --region "$REGION" \
    --instance-ids "$OLD_INSTANCE_ID"

echo "Creating new instance..."

NEW_INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI_ID" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET_ID" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "New Instance ID: $NEW_INSTANCE_ID"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$NEW_INSTANCE_ID"

echo "Attaching EBS volume..."

aws ec2 attach-volume \
    --region "$REGION" \
    --volume-id "$VOLUME_ID" \
    --instance-id "$NEW_INSTANCE_ID" \
    --device /dev/sdf

echo "New Instance ID: $NEW_INSTANCE_ID"
echo "EBS Volume ID: $VOLUME_ID"
