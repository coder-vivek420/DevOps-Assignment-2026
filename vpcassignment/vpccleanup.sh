#!/bin/bash

REGION="us-east-1"

echo "======================================"
echo "        AWS FULL RESOURCE AUDIT"
echo "======================================"


echo ""
echo "1. IAM USERS"
echo "--------------------------------------"
aws iam list-users \
--query "Users[*].UserName"



echo ""
echo "2. IAM ROLES"
echo "--------------------------------------"
aws iam list-roles \
--query "Roles[*].RoleName"



echo ""
echo "3. S3 BUCKETS"
echo "--------------------------------------"
aws s3 ls



echo ""
echo "4. EC2 INSTANCES"
echo "--------------------------------------"

aws ec2 describe-instances \
--query "Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType,PublicIpAddress]" \
--region $REGION



echo ""
echo "5. VPC CHECK"
echo "--------------------------------------"

aws ec2 describe-vpcs \
--query "Vpcs[*].[VpcId,CidrBlock,IsDefault]" \
--region $REGION



echo ""
echo "6. SUBNETS"
echo "--------------------------------------"

aws ec2 describe-subnets \
--query "Subnets[*].[SubnetId,VpcId,CidrBlock]" \
--region $REGION



echo ""
echo "7. NAT GATEWAYS"
echo "--------------------------------------"

aws ec2 describe-nat-gateways \
--query "NatGateways[*].[NatGatewayId,State,VpcId]" \
--region $REGION



echo ""
echo "8. ELASTIC IPs"
echo "--------------------------------------"

aws ec2 describe-addresses \
--query "Addresses[*].[AllocationId,PublicIp]" \
--region $REGION



echo ""
echo "9. SECURITY GROUPS"
echo "--------------------------------------"

aws ec2 describe-security-groups \
--query "SecurityGroups[*].[GroupId,GroupName,VpcId]" \
--region $REGION



echo ""
echo "10. INTERNET GATEWAYS"
echo "--------------------------------------"

aws ec2 describe-internet-gateways \
--query "InternetGateways[*].[InternetGatewayId,Attachments[0].VpcId]" \
--region $REGION



echo ""
echo "11. ROUTE TABLES"
echo "--------------------------------------"

aws ec2 describe-route-tables \
--query "RouteTables[*].[RouteTableId,VpcId]" \
--region $REGION



echo ""
echo "12. KEY PAIRS"
echo "--------------------------------------"

aws ec2 describe-key-pairs \
--query "KeyPairs[*].KeyName" \
--region $REGION



echo ""
echo "13. EBS VOLUMES"
echo "--------------------------------------"

aws ec2 describe-volumes \
--query "Volumes[*].[VolumeId,State,Size]" \
--region $REGION



echo ""
echo "======================================"
echo "        AUDIT COMPLETED"
echo "======================================"
