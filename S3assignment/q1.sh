#!/bin/bash

bucket_name="mybucket-$RANDOM-$RANDOM"

echo "Bucket name: $bucket_name"

aws s3 mb s3://$bucket_name --region us-east-1

aws s3 cp myscript.sh s3://$bucket_name/

echo "Bucket contents:"
aws s3 ls s3://$bucket_name/

echo "File contents:"
aws s3 cp s3://$bucket_name/myscript.sh -

aws s3 rm s3://$bucket_name/myscript.sh

aws s3 rb s3://$bucket_name

echo "Bucket deleted"
