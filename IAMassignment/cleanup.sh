#!/bin/bash

echo "===== IAM USERS ====="
aws iam list-users \
--query "Users[?UserName=='Test' || UserName=='Test2'].UserName" \
--output table

echo ""
echo "===== IAM GROUP ====="
aws iam get-group \
--group-name testing \
--query "Group.GroupName" \
--output table

echo ""
echo "===== IAM ROLE ====="
aws iam get-role \
--role-name Tester-role \
--query "Role.RoleName" \
--output table

echo ""
echo "===== IAM POLICY ====="
aws iam list-policies \
--scope Local \
--query "Policies[?PolicyName=='Tester-Policy'].PolicyName" \
--output table
