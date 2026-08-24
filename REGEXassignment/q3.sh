#!/bin/bash

awk -F, '$0 ~ /^j/ && $0 ~ /n$/ {print $0}' datafile.csv
