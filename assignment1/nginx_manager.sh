#!/bin/bash

nginx -v
if [ $? -eq 0 ]
   then 
      echo "nginx is installed"
else 
    sudo apt install nginx
fi

sudo systemctl start nginx

ls -l /var/www/html/

sudo cp /var/www/html/index.html /var/www/html/backup.html

cd /var/www/html/
cat > index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>NEW INDEX PAGEE Website</title>
</head>
<body>
    <h1>Hello Rasmi!</h1>
</body>
</html>
EOF

sudo systemctl restart nginx

top -bn1 | head -15

free -h

df -h

sudo systemctl status nginx
