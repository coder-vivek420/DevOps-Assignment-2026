terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}
provider "aws" {
  region = "us-east-1"
}
resource "aws_instance" "web" {
  ami           = "ami-0c7217cdde317cfec"
  instance_type = "t3.micro"
  key_name      = "mykey"
  subnet_id = "subnet-0b91b73546ff0007a"
  vpc_security_group_ids = [
    "sg-092869ec123333af1"
  ]
  tags = {
    Name = "terraform-provisioner-server"
  }
  provisioner "file" {
    source      = "provisioners.sh"
    destination = "/home/ubuntu/provisioners.sh"
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("/home/rasmi-ranjan-rout/Desktop/devops/terraform-assignment/mykey.pem")
      host        = self.public_ip
    }
  }
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ubuntu/provisioners.sh",
      "sudo /home/ubuntu/provisioners.sh"
    ]
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("/home/rasmi-ranjan-rout/Desktop/devops/terraform-assignment/mykey.pem")
      host        = self.public_ip
    }
  }
}
