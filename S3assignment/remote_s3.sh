#!/bin/bash
set -e
REGION="us-east-1"
BUCKET_NAME="q4-bucket-$(date +%s)"
ACCESS_POINT_NAME="q4-access-point-$(date +%s)"
aws s3api create-bucket \
    --region "$REGION" \
    --bucket "$BUCKET_NAME"
ACCOUNT_ID=$(aws sts get-caller-identity \
    --query 'Account' \
    --output text)
aws s3control create-access-point \
    --account-id "$ACCOUNT_ID" \
    --name "$ACCESS_POINT_NAME" \
    --bucket "$BUCKET_NAME" \
    --region "$REGION"
echo "Bucket: $BUCKET_NAME"
echo "Access Point: $ACCESS_POINT_NAME"
