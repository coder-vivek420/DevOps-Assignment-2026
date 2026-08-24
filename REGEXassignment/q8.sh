#!/bin/bash

ifconfig | grep 'inet ' | awk '{
print "IPv4:", $2
print "Mask:", $4
print "Broadcast:", $6
print ""
}'
