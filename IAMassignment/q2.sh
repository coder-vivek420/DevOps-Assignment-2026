#!/bin/bash

aws iam create-role \
--role-name Tester-role \
--assume-role-policy-document file://trust.json

aws iam create-policy \
--policy-name Tester-Policy \
--policy-document '{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:Get*",
      "Resource": "*"
    }
  ]
}'

arn=$(aws iam list-policies \
--scope Local \
--query "Policies[?PolicyName=='Tester-Policy'].Arn" \
--output text)

aws iam attach-role-policy \
--role-name Tester-role \
--policy-arn "$arn"
