#!/bin/bash

REGION="us-east-1"
ACCOUNT_ID="042724764387"

echo "===== S3 BUCKETS ====="
aws s3api list-buckets \
    --query 'Buckets[].Name' \
    --output table

echo
echo "===== Q4 ACCESS POINTS ====="
aws s3control list-access-points \
    --account-id "$ACCOUNT_ID" \
    --region "$REGION" \
    --query 'AccessPointList[?contains(Name, `q4`)].Name' \
    --output table

echo
echo "===== Q4 IAM ROLES ====="
aws iam list-roles \
    --query 'Roles[?contains(RoleName, `Q4`)].RoleName' \
    --output table

echo
echo "===== Q4 INSTANCE PROFILES ====="
aws iam list-instance-profiles \
    --query 'InstanceProfiles[?contains(InstanceProfileName, `Q4`)].InstanceProfileName' \
    --output table

echo
echo "===== KEY PAIRS ====="
aws ec2 describe-key-pairs \
    --region "$REGION" \
    --query 'KeyPairs[].KeyName' \
    --output table

echo
echo "===== EC2 ====="
aws ec2 describe-instances \
    --region "$REGION" \
    --query 'Reservations[].Instances[?State.Name!=`terminated`].[InstanceId,State.Name]' \
    --output table

echo
echo "===== VPC ====="
aws ec2 describe-vpcs \
    --region "$REGION" \
    --query 'Vpcs[].[VpcId,CidrBlock,IsDefault]' \
    --output table

echo
echo "===== SECURITY GROUP ====="
aws ec2 describe-security-groups \
    --region "$REGION" \
    --query 'SecurityGroups[].[GroupId,GroupName,VpcId]' \
    --output table

echo
echo "===== VERIFICATION COMPLETE ====="
