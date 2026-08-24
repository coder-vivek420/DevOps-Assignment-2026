docker pull nginx
docker images
docker tag nginx mynginx
docker images
docker login
docker tag mynginx userrasmi07/mynginx
docker push userrasmi07/mynginx
