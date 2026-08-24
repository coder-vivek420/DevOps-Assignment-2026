#!/bin/bash

REGION="us-east-1"
VPC_ID="vpc-0e55a34a0ef378179"
SG_ID="sg-094727d443dec4b42"

echo "======================================"
echo " FINAL SAFE CLEANUP"
echo "======================================"

echo
echo "===== CHECKING VPC ====="

VPC=$(aws ec2 describe-vpcs \
--vpc-ids $VPC_ID \
--region $REGION \
--query 'Vpcs[0].VpcId' \
--output text 2>/dev/null || true)

if [ "$VPC" == "None" ] || [ -z "$VPC" ]; then
    echo "MyVPC already deleted."
    exit 0
fi

echo "MyVPC found: $VPC"


echo
echo "===== DELETING CUSTOM SECURITY GROUP ====="

SG=$(aws ec2 describe-security-groups \
--group-ids $SG_ID \
--region $REGION \
--query 'SecurityGroups[0].GroupId' \
--output text 2>/dev/null || true)

if [ "$SG" == "$SG_ID" ]; then
    echo "Deleting q5-web-sg: $SG_ID"

    aws ec2 delete-security-group \
    --group-id $SG_ID \
    --region $REGION
else
    echo "q5-web-sg already deleted."
fi


echo
echo "===== RELEASING UNUSED ELASTIC IPs ====="

aws ec2 release-address \
--allocation-id eipalloc-0bf2c8ebe05c76069 \
--region $REGION 2>/dev/null || true

aws ec2 release-address \
--allocation-id eipalloc-048030ea9f79ac7e7 \
--region $REGION 2>/dev/null || true


echo
echo "===== DELETING MyVPC ====="

aws ec2 delete-vpc \
--vpc-id $VPC_ID \
--region $REGION

echo
echo "======================================"
echo " CLEANUP COMPLETED"
echo "======================================"

echo
echo "Default VPC was NOT touched."
echo "IAM users were NOT touched."

echo
echo "===== REMAINING VPCS ====="

aws ec2 describe-vpcs \
--region $REGION \
--query 'Vpcs[].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' \
--output table
