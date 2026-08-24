#!/bin/bash

apt update -y
apt install -y docker.io mysql-server

systemctl enable --now docker
systemctl enable --now mysql

mysql -e "CREATE DATABASE testdb;"
mysql -e "SHOW DATABASES;"  
