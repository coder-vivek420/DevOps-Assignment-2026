#!/bin/bash
source vars.env
echo "VPC: $VPC_ID"
AZ=$(aws ec2 describe-availability-zones \
    --query 'AvailabilityZones[0].ZoneName' \
    --output text)
echo "Using Availability Zone: $AZ"
PUBLIC_SUBNET=$(aws ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block 10.0.1.0/24 \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)
PRIVATE_SUBNET=$(aws ec2 create-subnet \
    --vpc-id "$VPC_ID" \
    --cidr-block 10.0.2.0/24 \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)
echo "PUBLIC_SUBNET=$PUBLIC_SUBNET" >> vars.env
echo "PRIVATE_SUBNET=$PRIVATE_SUBNET" >> vars.env
echo ""
echo "Public Subnet:  $PUBLIC_SUBNET"
echo "Private Subnet: $PRIVATE_SUBNET"
echo ""
echo "Subnet Verification:"
aws ec2 describe-subnets \
    --subnet-ids "$PUBLIC_SUBNET" "$PRIVATE_SUBNET" \
    --query 'Subnets[*].[SubnetId,CidrBlock,AvailabilityZone]' \
    --output table
