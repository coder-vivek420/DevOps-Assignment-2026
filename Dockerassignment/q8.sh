#!/bin/bash
sudo apt update
sudo apt install apache2 -y
sudo systemctl start apache2
sudo systemctl enable apache2
echo "<html>
<head>
<title>Apache Welcome Page</title>
</head>
<body>
<h1>Welcome to Apache Server</h1>
<h2>Name: Rasmi Ranjan Rout</h2>
</body>
</html>" | sudo tee /var/www/html/index.html
sudo systemctl restart apache2
echo "Apache installed successfully"
echo "Open the EC2 Public IP in browser"
