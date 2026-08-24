#!/bin/bash

REGION="us-east-1"

echo "======================================"
echo " FINAL AWS VERIFICATION"
echo "======================================"

echo
echo "===== VPCS ====="
aws ec2 describe-vpcs \
--region $REGION \
--query 'Vpcs[].[VpcId,CidrBlock,Tags[?Key==`Name`].Value|[0]]' \
--output table

echo
echo "===== NON-DEFAULT SECURITY GROUPS ====="
aws ec2 describe-security-groups \
--region $REGION \
--query 'SecurityGroups[?GroupName!=`default`].[GroupId,GroupName,VpcId]' \
--output table

echo
echo "===== EC2 INSTANCES ====="
aws ec2 describe-instances \
--region $REGION \
--query 'Reservations[].Instances[].[InstanceId,State.Name,VpcId,PrivateIpAddress,PublicIpAddress]' \
--output table

echo
echo "===== NAT GATEWAYS ====="
aws ec2 describe-nat-gateways \
--region $REGION \
--filter Name=state,Values=available,pending,deleting,failed \
--query 'NatGateways[].[NatGatewayId,VpcId,State]' \
--output table

echo
echo "===== ELASTIC IPs ====="
aws ec2 describe-addresses \
--region $REGION \
--query 'Addresses[].[AllocationId,PublicIp,AssociationId]' \
--output table

echo
echo "===== INTERNET GATEWAYS ====="
aws ec2 describe-internet-gateways \
--region $REGION \
--query 'InternetGateways[].[InternetGatewayId,Attachments[0].VpcId,Attachments[0].State]' \
--output table

echo
echo "===== CUSTOM SUBNETS ====="
aws ec2 describe-subnets \
--region $REGION \
--query 'Subnets[?VpcId!=`vpc-05a75e665deb38a32`].[SubnetId,VpcId,CidrBlock]' \
--output table

echo
echo "===== IAM USERS ====="
aws iam list-users \
--query 'Users[].UserName' \
--output table

echo
echo "======================================"
echo " VERIFICATION COMPLETE"
echo "======================================"
