#!/bin/bash

set -e

REGION="us-east-1"
KEY="mykey"

create_vpc()
{
VPC=$(aws ec2 describe-vpcs \
--region $REGION \
--filters "Name=tag:Name,Values=q9-vpc" \
--query "Vpcs[0].VpcId" \
--output text)

if [ "$VPC" == "None" ]
then
VPC=$(aws ec2 create-vpc \
--cidr-block 10.0.0.0/16 \
--region $REGION \
--query "Vpc.VpcId" \
--output text)

aws ec2 create-tags \
--resources $VPC \
--region $REGION \
--tags Key=Name,Value=q9-vpc
fi

echo "VPC: $VPC"
}

create_subnets()
{
PUBLIC=$(aws ec2 describe-subnets \
--region $REGION \
--filters "Name=vpc-id,Values=$VPC" \
"Name=tag:Name,Values=q9-public-subnet" \
--query "Subnets[0].SubnetId" \
--output text)

if [ "$PUBLIC" == "None" ]
then
PUBLIC=$(aws ec2 create-subnet \
--vpc-id $VPC \
--cidr-block 10.0.1.0/24 \
--region $REGION \
--query "Subnet.SubnetId" \
--output text)

aws ec2 create-tags \
--resources $PUBLIC \
--region $REGION \
--tags Key=Name,Value=q9-public-subnet
fi

PRIVATE=$(aws ec2 describe-subnets \
--region $REGION \
--filters "Name=vpc-id,Values=$VPC" \
"Name=tag:Name,Values=q9-private-subnet" \
--query "Subnets[0].SubnetId" \
--output text)

if [ "$PRIVATE" == "None" ]
then
PRIVATE=$(aws ec2 create-subnet \
--vpc-id $VPC \
--cidr-block 10.0.2.0/24 \
--region $REGION \
--query "Subnet.SubnetId" \
--output text)

aws ec2 create-tags \
--resources $PRIVATE \
--region $REGION \
--tags Key=Name,Value=q9-private-subnet
fi
}

setup_igw_and_route()
{
IGW=$(aws ec2 describe-internet-gateways \
--region $REGION \
--filters "Name=attachment.vpc-id,Values=$VPC" \
--query "InternetGateways[0].InternetGatewayId" \
--output text)

if [ "$IGW" == "None" ]
then
IGW=$(aws ec2 create-internet-gateway \
--region $REGION \
--query "InternetGateway.InternetGatewayId" \
--output text)

aws ec2 attach-internet-gateway \
--internet-gateway-id $IGW \
--vpc-id $VPC \
--region $REGION
fi

RT=$(aws ec2 describe-route-tables \
--region $REGION \
--filters "Name=vpc-id,Values=$VPC" \
"Name=tag:Name,Values=q9-public-rt" \
--query "RouteTables[0].RouteTableId" \
--output text)

if [ "$RT" == "None" ]
then
RT=$(aws ec2 create-route-table \
--vpc-id $VPC \
--region $REGION \
--query "RouteTable.RouteTableId" \
--output text)

aws ec2 create-tags \
--resources $RT \
--region $REGION \
--tags Key=Name,Value=q9-public-rt
fi

aws ec2 create-route \
--route-table-id $RT \
--destination-cidr-block 0.0.0.0/0 \
--gateway-id $IGW \
--region $REGION 2>/dev/null || true

aws ec2 associate-route-table \
--route-table-id $RT \
--subnet-id $PUBLIC \
--region $REGION 2>/dev/null || true
}

setup_nat_and_route()
{
NAT=$(aws ec2 describe-nat-gateways \
--region $REGION \
--filter "Name=vpc-id,Values=$VPC" \
"Name=tag:Name,Values=q9-nat-gateway" \
--query "NatGateways[0].NatGatewayId" \
--output text)

if [ "$NAT" == "None" ]
then
EIP=$(aws ec2 allocate-address \
--domain vpc \
--region $REGION \
--query AllocationId \
--output text)

NAT=$(aws ec2 create-nat-gateway \
--subnet-id $PUBLIC \
--allocation-id $EIP \
--region $REGION \
--query NatGateway.NatGatewayId \
--output text)

aws ec2 create-tags \
--resources $NAT \
--region $REGION \
--tags Key=Name,Value=q9-nat-gateway
fi

aws ec2 wait nat-gateway-available \
--nat-gateway-ids $NAT \
--region $REGION

PRIVATE_RT=$(aws ec2 describe-route-tables \
--region $REGION \
--filters "Name=vpc-id,Values=$VPC" \
"Name=tag:Name,Values=q9-private-rt" \
--query "RouteTables[0].RouteTableId" \
--output text)

if [ "$PRIVATE_RT" == "None" ]
then
PRIVATE_RT=$(aws ec2 create-route-table \
--vpc-id $VPC \
--region $REGION \
--query "RouteTable.RouteTableId" \
--output text)

aws ec2 create-tags \
--resources $PRIVATE_RT \
--region $REGION \
--tags Key=Name,Value=q9-private-rt
fi

aws ec2 create-route \
--route-table-id $PRIVATE_RT \
--destination-cidr-block 0.0.0.0/0 \
--nat-gateway-id $NAT \
--region $REGION 2>/dev/null || true

aws ec2 associate-route-table \
--route-table-id $PRIVATE_RT \
--subnet-id $PRIVATE \
--region $REGION 2>/dev/null || true
}

launch_instances()
{
AMI=$(aws ec2 describe-images \
--owners 099720109477 \
--region $REGION \
--filters \
"Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
"Name=state,Values=available" \
--query "Images | sort_by(@,&CreationDate)[-1].ImageId" \
--output text)

SG=$(aws ec2 describe-security-groups \
--region $REGION \
--filters "Name=vpc-id,Values=$VPC" \
"Name=group-name,Values=q9-sg" \
--query "SecurityGroups[0].GroupId" \
--output text)

if [ "$SG" == "None" ]
then
SG=$(aws ec2 create-security-group \
--group-name q9-sg \
--description ssh \
--vpc-id $VPC \
--region $REGION \
--query GroupId \
--output text)

aws ec2 authorize-security-group-ingress \
--group-id $SG \
--protocol tcp \
--port 22 \
--cidr 0.0.0.0/0 \
--region $REGION
fi

PUBLIC_INSTANCE=$(aws ec2 describe-instances \
--region $REGION \
--filters "Name=tag:Name,Values=q9-public-server" \
"Name=instance-state-name,Values=pending,running,stopping,stopped" \
--query "Reservations[0].Instances[0].InstanceId" \
--output text)

if [ "$PUBLIC_INSTANCE" == "None" ]
then
PUBLIC_INSTANCE=$(aws ec2 run-instances \
--image-id $AMI \
--instance-type t3.micro \
--subnet-id $PUBLIC \
--security-group-ids $SG \
--key-name $KEY \
--associate-public-ip-address \
--region $REGION \
--query "Instances[0].InstanceId" \
--output text)

aws ec2 create-tags \
--resources $PUBLIC_INSTANCE \
--region $REGION \
--tags Key=Name,Value=q9-public-server
fi

PRIVATE_INSTANCE=$(aws ec2 describe-instances \
--region $REGION \
--filters "Name=tag:Name,Values=q9-private-server" \
"Name=instance-state-name,Values=pending,running,stopping,stopped" \
--query "Reservations[0].Instances[0].InstanceId" \
--output text)

if [ "$PRIVATE_INSTANCE" == "None" ]
then
PRIVATE_INSTANCE=$(aws ec2 run-instances \
--image-id $AMI \
--instance-type t3.micro \
--subnet-id $PRIVATE \
--security-group-ids $SG \
--key-name $KEY \
--no-associate-public-ip-address \
--region $REGION \
--query "Instances[0].InstanceId" \
--output text)

aws ec2 create-tags \
--resources $PRIVATE_INSTANCE \
--region $REGION \
--tags Key=Name,Value=q9-private-server
fi

echo "Public Instance: $PUBLIC_INSTANCE"
echo "Private Instance: $PRIVATE_INSTANCE"
}

create_vpc
create_subnets
setup_igw_and_route
setup_nat_and_route
launch_instances

echo "Q9 Completed"
