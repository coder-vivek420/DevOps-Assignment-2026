#!/bin/bash

docker pull userrasmi07/getting-started:latest

docker rm -f my-getting-started 2>/dev/null

docker run -d \
    -p 8080:80 \
    --name my-getting-started \
    userrasmi07/getting-started:latest

docker ps
