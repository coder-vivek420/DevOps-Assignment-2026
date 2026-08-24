#!/bin/bash

aws iam create-user --user-name Test2

aws iam create-group --group-name testing

aws iam add-user-to-group \
--group-name testing \
--user-name Test

aws iam add-user-to-group \
--group-name testing \
--user-name Test2

aws iam attach-group-policy \
--group-name testing \
--policy-arn arn:aws:iam::042724764387:policy/Tester-Policy

aws iam get-group --group-name testing

aws iam list-attached-group-policies --group-name testing
