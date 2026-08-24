#!/bin/bash

REGION="us-east-1"

echo "=============================="
echo " Creating Private EC2 + NAT "
echo "=============================="

# 1. Create VPC
echo "Creating VPC..."

VPC_ID=$(aws ec2 create-vpc \
--cidr-block 10.0.0.0/16 \
--region $REGION \
--query "Vpc.VpcId" \
--output text)

echo "VPC Created: $VPC_ID"


# Enable DNS
aws ec2 modify-vpc-attribute \
--vpc-id $VPC_ID \
--enable-dns-support "{\"Value\":true}" \
--region $REGION

aws ec2 modify-vpc-attribute \
--vpc-id $VPC_ID \
--enable-dns-hostnames "{\"Value\":true}" \
--region $REGION


# 2. Internet Gateway
echo "Creating Internet Gateway..."

IGW_ID=$(aws ec2 create-internet-gateway \
--region $REGION \
--query "InternetGateway.InternetGatewayId" \
--output text)

echo "IGW Created: $IGW_ID"


echo "Attaching IGW..."

aws ec2 attach-internet-gateway \
--vpc-id $VPC_ID \
--internet-gateway-id $IGW_ID \
--region $REGION


# 3. Public Subnet
echo "Creating Public Subnet..."

PUBLIC_SUBNET=$(aws ec2 create-subnet \
--vpc-id $VPC_ID \
--cidr-block 10.0.1.0/24 \
--availability-zone us-east-1a \
--region $REGION \
--query "Subnet.SubnetId" \
--output text)

echo "Public Subnet: $PUBLIC_SUBNET"


# 4. Private Subnet
echo "Creating Private Subnet..."

PRIVATE_SUBNET=$(aws ec2 create-subnet \
--vpc-id $VPC_ID \
--cidr-block 10.0.2.0/24 \
--availability-zone us-east-1a \
--region $REGION \
--query "Subnet.SubnetId" \
--output text)

echo "Private Subnet: $PRIVATE_SUBNET"



# 5. Public Route Table
echo "Creating Public Route Table..."

PUBLIC_RT=$(aws ec2 create-route-table \
--vpc-id $VPC_ID \
--region $REGION \
--query "RouteTable.RouteTableId" \
--output text)


echo "Adding Internet Route..."

aws ec2 create-route \
--route-table-id $PUBLIC_RT \
--destination-cidr-block 0.0.0.0/0 \
--gateway-id $IGW_ID \
--region $REGION


aws ec2 associate-route-table \
--subnet-id $PUBLIC_SUBNET \
--route-table-id $PUBLIC_RT \
--region $REGION



# 6. NAT Gateway
echo "Allocating Elastic IP..."

EIP_ALLOC=$(aws ec2 allocate-address \
--domain vpc \
--region $REGION \
--query "AllocationId" \
--output text)


echo "Creating NAT Gateway..."

NAT_ID=$(aws ec2 create-nat-gateway \
--subnet-id $PUBLIC_SUBNET \
--allocation-id $EIP_ALLOC \
--region $REGION \
--query "NatGateway.NatGatewayId" \
--output text)


echo "Waiting for NAT Gateway..."

aws ec2 wait nat-gateway-available \
--nat-gateway-ids $NAT_ID \
--region $REGION



# 7. Private Route Table
echo "Creating Private Route Table..."

PRIVATE_RT=$(aws ec2 create-route-table \
--vpc-id $VPC_ID \
--region $REGION \
--query "RouteTable.RouteTableId" \
--output text)


echo "Adding NAT Route..."

aws ec2 create-route \
--route-table-id $PRIVATE_RT \
--destination-cidr-block 0.0.0.0/0 \
--nat-gateway-id $NAT_ID \
--region $REGION


aws ec2 associate-route-table \
--subnet-id $PRIVATE_SUBNET \
--route-table-id $PRIVATE_RT \
--region $REGION



# 8. Security Group
echo "Creating Security Group..."

SG_ID=$(aws ec2 create-security-group \
--group-name private-ec2-sg \
--description "Private EC2 Security Group" \
--vpc-id $VPC_ID \
--region $REGION \
--query "GroupId" \
--output text)

echo "Security Group: $SG_ID"



# 9. Ubuntu AMI
echo "Getting Ubuntu AMI..."

AMI_ID=$(aws ec2 describe-images \
--owners 099720109477 \
--filters \
"Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
"Name=state,Values=available" \
--region $REGION \
--query 'Images | sort_by(@,&CreationDate)[-1].ImageId' \
--output text)


echo "AMI: $AMI_ID"



# 10. Launch Private EC2
echo "Launching Private EC2..."

INSTANCE_ID=$(aws ec2 run-instances \
--image-id $AMI_ID \
--instance-type t3.micro \
--subnet-id $PRIVATE_SUBNET \
--security-group-ids $SG_ID \
--tag-specifications \
'ResourceType=instance,Tags=[{Key=Name,Value=Private-EC2}]' \
--region $REGION \
--query "Instances[0].InstanceId" \
--output text)


echo "EC2 Created: $INSTANCE_ID"


echo "Waiting for EC2 running..."

aws ec2 wait instance-running \
--instance-ids $INSTANCE_ID \
--region $REGION



echo ""
echo "=============================="
echo "        FINAL OUTPUT"
echo "=============================="

aws ec2 describe-instances \
--instance-ids $INSTANCE_ID \
--region $REGION \
--query "Reservations[*].Instances[*].[InstanceId,PrivateIpAddress,PublicIpAddress,State.Name]" \
--output table


echo ""
echo "VPC ID        : $VPC_ID"
echo "PublicSubnet  : $PUBLIC_SUBNET"
echo "PrivateSubnet : $PRIVATE_SUBNET"
echo "NAT Gateway   : $NAT_ID"
echo "Security Group: $SG_ID"

echo "=============================="
echo "       SETUP COMPLETED"
echo "=============================="
