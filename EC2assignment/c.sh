#!/bin/bash

REGION="us-east-1"

Q1_INSTANCE="i-0361fb5615cd672a5"
Q2_INSTANCE="i-013c7298294d9fbc7"
VOLUME="vol-0d1a5829b949af1cc"

echo "Terminating Q1 instance..."
aws ec2 terminate-instances \
    --region "$REGION" \
    --instance-ids "$Q1_INSTANCE" 2>/dev/null || true

echo "Terminating Q2 instance..."
aws ec2 terminate-instances \
    --region "$REGION" \
    --instance-ids "$Q2_INSTANCE" 2>/dev/null || true

echo "Waiting for instances to terminate..."

aws ec2 wait instance-terminated \
    --region "$REGION" \
    --instance-ids "$Q1_INSTANCE" 2>/dev/null || true

aws ec2 wait instance-terminated \
    --region "$REGION" \
    --instance-ids "$Q2_INSTANCE" 2>/dev/null || true

echo "Deleting Q2 EBS volume..."

aws ec2 delete-volume \
    --region "$REGION" \
    --volume-id "$VOLUME" 2>/dev/null || true

echo "Q1 and Q2 resources cleaned."
