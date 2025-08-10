provider "aws" {
region = var.aws_region
}

# 1. Create VPC
resource "aws_vpc" "custom_vpc" {
cidr_block = "192.0.0.0/16"
enable_dns_support = true
enable_dns_hostnames = true

tags = {
Name = "custom_vpc"
}
}

# 2. Create Public Subnet
resource "aws_subnet" "public_subnet" {
vpc_id = aws_vpc.custom_vpc.id
cidr_block = "192.0.2.0/24" # /20 is too large for a /16 VPC block and might overlap in future. Use /24 for better practice.
availability_zone = "us-east-1a"
map_public_ip_on_launch = true

tags = {
Name = "public_subnet"
}
}

# 3. Create Internet Gateway
resource "aws_internet_gateway" "igw" {
vpc_id = aws_vpc.custom_vpc.id

tags = {
Name = "igw"
}
}

# 4. Create Route Table and Route
resource "aws_route_table" "public_rt" {
vpc_id = aws_vpc.custom_vpc.id

route {
cidr_block = "0.0.0.0/0"
gateway_id = aws_internet_gateway.igw.id
}

tags = {
Name = "public_rt"
}
}

# 5. Associate Route Table with Subnet
resource "aws_route_table_association" "public_assoc" {
subnet_id = aws_subnet.public_subnet.id
route_table_id = aws_route_table.public_rt.id
}

# 6. Create Security Group (Allow SSH on port 22)
resource "aws_security_group" "web_sg" {
name = "allow_ssh"
description = "Allow SSH inbound traffic"
vpc_id = aws_vpc.custom_vpc.id

ingress {
description = "SSH"
from_port = 22
to_port = 22
protocol = "tcp"
cidr_blocks = ["0.0.0.0/0"]
}

egress {
from_port = 0
to_port = 0
protocol = "-1"
cidr_blocks = ["0.0.0.0/0"]
}

tags = {
Name = "web_sg"
}
}

# 7. Launch 3 EC2 Instances in the Public Subnet
resource "aws_instance" "web" {
count = 3
ami = "ami-0c101f26f147fa7fd" # Amazon Linux 2023 AMI (us-east-1)
instance_type = var.instance_type
subnet_id = aws_subnet.public_subnet.id
key_name = "my-key"

vpc_security_group_ids = [aws_security_group.web_sg.id] # <<-- Fix: use `vpc_security_group_ids` not `security_groups`

tags = {
Name = "WebInstance-${count.index + 1}"
}
}