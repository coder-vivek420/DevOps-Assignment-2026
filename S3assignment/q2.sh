#!/bin/bash
bucket_name="q2bucket-13654"
cat > policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": "*",
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::$bucket_name/*"
        }
    ]
}
EOF
aws s3api put-public-access-block \
--bucket $bucket_name \
--public-access-block-configuration \
BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false
aws s3api put-bucket-policy \
--bucket $bucket_name \
--policy file://policy.json
echo "Bucket policy modified"
aws s3api get-bucket-policy \
--bucket $bucket_name
