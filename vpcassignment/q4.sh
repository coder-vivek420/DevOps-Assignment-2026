#!/bin/bash
source vars.env
echo "Creating Route Table..."
RT_PUBLIC=$(aws ec2 create-route-table \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)
echo "Adding route to Internet Gateway..."
aws ec2 create-route \
    --route-table-id "$RT_PUBLIC" \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id "$IGW_ID"
echo "Associating with Public Subnet..."
aws ec2 associate-route-table \
    --route-table-id "$RT_PUBLIC" \
    --subnet-id "$PUBLIC_SUBNET"
echo "RT_PUBLIC=$RT_PUBLIC" >> vars.env
echo ""
echo "Route Table Verification:"
aws ec2 describe-route-tables \
    --route-table-ids "$RT_PUBLIC" \
    --query 'RouteTables[*].[RouteTableId,Routes[?DestinationCidrBlock==`0.0.0.0/0`].DestinationCidrBlock | [0]]' \
    --output table
