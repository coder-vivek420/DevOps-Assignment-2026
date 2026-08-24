#!/bin/bash
REGION="us-east-1"
AMI="ami-052355af2a014bd2c"
KEY="mykey"
VPC_ID=$(aws ec2 create-vpc \
    --cidr-block 10.5.0.0/16 \
    --region $REGION \
    --query 'Vpc.VpcId' \
    --output text) || exit 1
SUBNET1=$(aws ec2 create-subnet \
    --vpc-id $VPC_ID \
    --cidr-block 10.5.1.0/24 \
    --availability-zone us-east-1a \
    --region $REGION \
    --query 'Subnet.SubnetId' \
    --output text) || exit 1
SUBNET2=$(aws ec2 create-subnet \
    --vpc-id $VPC_ID \
    --cidr-block 10.5.2.0/24 \
    --availability-zone us-east-1b \
    --region $REGION \
    --query 'Subnet.SubnetId' \
    --output text) || exit 1
IGW_ID=$(aws ec2 create-internet-gateway \
    --region $REGION \
    --query 'InternetGateway.InternetGatewayId' \
    --output text) || exit 1
aws ec2 attach-internet-gateway \
    --internet-gateway-id $IGW_ID \
    --vpc-id $VPC_ID \
    --region $REGION || exit 1
RT1=$(aws ec2 create-route-table \
    --vpc-id $VPC_ID \
    --region $REGION \
    --query 'RouteTable.RouteTableId' \
    --output text) || exit 1
RT2=$(aws ec2 create-route-table \
    --vpc-id $VPC_ID \
    --region $REGION \
    --query 'RouteTable.RouteTableId' \
    --output text) || exit 1
aws ec2 create-route \
    --route-table-id $RT1 \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id $IGW_ID \
    --region $REGION || exit 1
aws ec2 create-route \
    --route-table-id $RT2 \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id $IGW_ID \
    --region $REGION || exit 1
aws ec2 associate-route-table \
    --route-table-id $RT1 \
    --subnet-id $SUBNET1 \
    --region $REGION || exit 1
aws ec2 associate-route-table \
    --route-table-id $RT2 \
    --subnet-id $SUBNET2 \
    --region $REGION || exit 1
SG_ID=$(aws ec2 create-security-group \
    --group-name q7-sg-final \
    --description "Q7 Security Group" \
    --vpc-id $VPC_ID \
    --region $REGION \
    --query 'GroupId' \
    --output text) || exit 1
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 22 \
    --cidr 10.5.0.0/16 \
    --region $REGION || exit 1
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol icmp \
    --port -1 \
    --cidr 10.5.0.0/16 \
    --region $REGION || exit 1
INSTANCE1=$(aws ec2 run-instances \
    --image-id $AMI \
    --instance-type t3.micro \
    --key-name $KEY \
    --subnet-id $SUBNET1 \
    --security-group-ids $SG_ID \
    --associate-public-ip-address \
    --region $REGION \
    --query 'Instances[0].InstanceId' \
    --output text) || exit 1
INSTANCE2=$(aws ec2 run-instances \
    --image-id $AMI \
    --instance-type t3.micro \
    --key-name $KEY \
    --subnet-id $SUBNET2 \
    --security-group-ids $SG_ID \
    --associate-public-ip-address \
    --region $REGION \
    --query 'Instances[0].InstanceId' \
    --output text) || exit 1
echo
echo "===== Q7 COMPLETE ====="
echo "VPC: $VPC_ID"
echo "Subnet 1: $SUBNET1"
echo "Subnet 2: $SUBNET2"
echo "Internet Gateway: $IGW_ID"
echo "Route Table 1: $RT1"
echo "Route Table 2: $RT2"
echo "Security Group: $SG_ID"
echo "Instance 1: $INSTANCE1"
echo "Instance 2: $INSTANCE2"

aws ec2 describe-instances \
    --instance-ids $INSTANCE1 $INSTANCE2 \
    --region $REGION \
    --query 'Reservations[*].Instances[*].[InstanceId,PrivateIpAddress,PublicIpAddress,SubnetId,State.Name]' \
    --output table
