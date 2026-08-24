#!/bin/bash
bucket_name="website-$RANDOM-$RANDOM"
echo "Bucket name: $bucket_name"
aws s3 mb s3://$bucket_name --region us-east-1
cat > index.html <<EOF
<html>
<head>
    <title>My S3 Website</title>
</head>
<body>
    <h1>Hello from S3 Static Website</h1>
</body>
</html>
EOF
aws s3 cp index.html s3://$bucket_name/
aws s3api put-public-access-block \
--bucket $bucket_name \
--public-access-block-configuration \
BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false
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
aws s3api put-bucket-policy \
--bucket $bucket_name \
--policy file://policy.json
aws s3 website s3://$bucket_name/ \
--index-document index.html
echo "Website URL:"
echo "http://$bucket_name.s3-website-us-east-1.amazonaws.com"
echo "Testing website using curl:"
curl http://$bucket_name.s3-website-us-east-1.amazonaws.com
