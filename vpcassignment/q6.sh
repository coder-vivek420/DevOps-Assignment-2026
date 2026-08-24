#!/bin/bash
set -e
source vars.env
REGION="us-east-1"
PUBLIC_SUBNET=$(aws ec2 describe-subnets \
--filters "Name=vpc-id,Values=$VPC_ID" "Name=cidr-block,Values=10.0.1.0/24" \
--region $REGION --query "Subnets[0].SubnetId" --output text)
PRIVATE_SUBNET=$(aws ec2 describe-subnets \
--filters "Name=vpc-id,Values=$VPC_ID" "Name=cidr-block,Values=10.0.2.0/24" \
--region $REGION --query "Subnets[0].SubnetId" --output text)
EIP=$(aws ec2 allocate-address \
--domain vpc \
--region $REGION \
--query AllocationId \
--output text)
NAT=$(aws ec2 create-nat-gateway \
--subnet-id $PUBLIC_SUBNET \
--allocation-id $EIP \
--region $REGION \
--query NatGateway.NatGatewayId \
--output text)
aws ec2 wait nat-gateway-available \
--nat-gateway-ids $NAT \
--region $REGION
RT_PRIVATE=$(aws ec2 create-route-table \
--vpc-id $VPC_ID \
--region $REGION \
--query RouteTable.RouteTableId \
--output text)
aws ec2 create-route \
--route-table-id $RT_PRIVATE \
--destination-cidr-block 0.0.0.0/0 \
--nat-gateway-id $NAT
aws ec2 associate-route-table \
--route-table-id $RT_PRIVATE \
--subnet-id $PRIVATE_SUBNET
echo "EIP_ALLOCATION=$EIP" >> vars.env
echo "NAT_GATEWAY=$NAT" >> vars.env
echo "RT_PRIVATE=$RT_PRIVATE" >> vars.env
echo "EIP Allocation : $EIP"
echo "NAT Gateway    : $NAT"
echo "Route Table    : $RT_PRIVATE"
