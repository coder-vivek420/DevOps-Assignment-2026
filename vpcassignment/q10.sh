#!/bin/bash
set -e
REGION="us-east-1"
LOG="/var/log/vpc_audit.log"
ACCESS_LOG="access.log"
NAT_ID=$(aws ec2 describe-nat-gateways \
--region "$REGION" \
--filter "Name=state,Values=available" \
--query "NatGateways[0].NatGatewayId" \
--output text)
echo "============================" >> "$LOG"
echo "VPC Audit: $(date)" >> "$LOG"
echo "============================" >> "$LOG"
echo "NAT Gateway Status" >> "$LOG"
aws ec2 describe-nat-gateways \
--nat-gateway-ids "$NAT_ID" \
--region "$REGION" \
--query "NatGateways[0].[NatGatewayId,State]" \
--output table >> "$LOG"
echo "" >> "$LOG"
echo "EC2 Instance Status" >> "$LOG"
aws ec2 describe-instances \
--region "$REGION" \
--query "Reservations[*].Instances[*].[InstanceId,State.Name,PrivateIpAddress,PublicIpAddress]" \
--output table >> "$LOG"
if [ -f "$ACCESS_LOG" ]
then
echo "===== Access Log Analysis ====="
echo "Total Requests:"
wc -l "$ACCESS_LOG"
echo "Unique IPs:"
awk '{print $1}' "$ACCESS_LOG" | sort | uniq | wc -l
echo "Top 5 Requesting IPs:"
awk '{print $1}' "$ACCESS_LOG" | sort | uniq -c | sort -nr | head -5
echo "HTTP 500 Responses:"
grep ' 500 ' "$ACCESS_LOG"
sed -E 's/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/XXX.XXX.XXX.XXX/g' \
"$ACCESS_LOG" > safe_access.log
echo "Redacted log: safe_access.log"
else
echo "access.log not found"
fi
echo "Audit Completed"
echo "Log saved: $LOG"
