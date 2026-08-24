#!/bin/bash

awk -F, '$1 ~ /^s.*a$/ {print $1, $2, $3}' datafile.csv
