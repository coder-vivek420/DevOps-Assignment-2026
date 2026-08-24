#!/bin/bash

VPC_ID=$(aws ec2 create-vpc \
--cidr-block 10.0.0.0/16 \
--query 'Vpc.VpcId' \
--output text)

echo "VPC_ID=$VPC_ID" > vars.env

aws ec2 create-tags --resources $VPC_ID \
--tags Key=Name,Value=MyVPC

aws ec2 describe-vpcs --vpc-ids $VPC_ID \
--query 'Vpcs[*].VpcId'
