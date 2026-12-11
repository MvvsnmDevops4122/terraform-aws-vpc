
# ==================================================
# 1. CREATE VPC
# ==================================================
# VPC is an isolated virtual network in AWS.
# CIDR block defines the IP address range of the VPC.

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr

  # Default tenancy uses shared AWS hardware.
  instance_tenancy     = "default"

  # Enables DNS hostnames for instances inside the VPC.
  enable_dns_hostnames = true

  # merge() combines custom tags, common tags, and Name tag.
  tags = merge(
    var.vpc_tags,
    local.common_tags,
    {
      Name = local.common_name # roboshop-dev
    }
  )
}


# ==================================================
# 2. CREATE INTERNET GATEWAY (IGW)
# ==================================================
# Internet Gateway allows communication between
# the VPC and the internet.
# Attach the IGW to our VPC using vpc_id.

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.igw_tags,
    local.common_tags,
    {
      Name = local.common_name # roboshop-dev
    }
  )
}


# ==================================================
# 3. CREATE PUBLIC SUBNETS
# ==================================================
# Public subnets are used for resources that need
# direct internet connectivity, such as Load Balancers.
#
# count = number of public subnets to create.
# length() returns the number of CIDR blocks in the list.
#
# count.index starts from 0.
# It selects the corresponding CIDR block and AZ.
#
# Example:
# count.index = 0 -> First CIDR and first AZ
# count.index = 1 -> Second CIDR and second AZ
#
# map_public_ip_on_launch = true
# Automatically assigns public IPv4 addresses to
# instances launched in this subnet.

resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidr) # Number of public subnets to create.
  vpc_id                  = aws_vpc.main.id                # Associate the subnet with the VPC.
  cidr_block              = var.public_subnet_cidr[count.index]
  availability_zone       = local.azs_names[count.index]
  map_public_ip_on_launch = true # Automatically assign public IPs to instances in this subnet.

  tags = merge(
    var.public_subnet_tags,
    local.common_tags,
    {
      # split() extracts the AZ suffix from the AZ name.
      # Example: us-east-1a -> 1a
      # Final name: roboshop-dev-public-1a
      Name = "${local.common_name}-public-${split("-", local.azs_names[count.index])[2]}"
    }
  )
}


# ==================================================
# 4. CREATE PRIVATE SUBNETS
# ==================================================
# Private subnets are generally used for application servers.
# They do not automatically assign public IP addresses.
# Internet access can be provided through a NAT Gateway.
#
# count creates multiple private subnets.
# count.index selects the corresponding CIDR and AZ.

resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidr)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr[count.index]
  availability_zone = local.azs_names[count.index]

  tags = merge(
    var.private_subnet_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-private-1a
      Name = "${local.common_name}-private-${split("-", local.azs_names[count.index])[2]}"
    }
  )
}


# ==================================================
# 5. CREATE DATABASE SUBNETS
# ==================================================
# Database subnets are used for database resources
# such as RDS, MySQL, and other database services.
#
# count creates multiple database subnets.
# count.index selects the corresponding CIDR and AZ.

resource "aws_subnet" "database" {
  count             = length(var.database_subnet_cidr)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.database_subnet_cidr[count.index]
  availability_zone = local.azs_names[count.index]

  tags = merge(
    var.database_subnet_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-database-1a
      Name = "${local.common_name}-database-${split("-", local.azs_names[count.index])[2]}"
    }
  )
}


# ==================================================
# 6. CREATE DATABASE SUBNET GROUP
# ==================================================
# A DB Subnet Group groups database subnets
# from multiple Availability Zones.
#
# RDS uses this subnet group to select subnets
# when creating a database instance.
#
# [*].id retrieves the IDs of all database subnets.

resource "aws_db_subnet_group" "default" {
  name       = local.common_name
  subnet_ids = aws_subnet.database[*].id

  tags = local.common_tags
}


# ==================================================
# 7. CREATE PUBLIC ROUTE TABLE
# ==================================================
# Route Table contains rules that determine where
# network traffic from associated subnets should go.
#
# This route table will be associated with public subnets.
# We will add a route to the Internet Gateway later.
#
# The VPC local route is automatically added by AWS.

resource "aws_route_table" "public-rt" {
  vpc_id = aws_vpc.main.id # Associate the route table with the VPC.

  tags = merge(
    var.public_route_table_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-public-rt
      Name = "${local.common_name}-public-rt"
    }
  )
}


# ==================================================
# 8. CREATE PRIVATE ROUTE TABLE
# ==================================================
# This route table will be associated with private subnets.
# We will add a route to the NAT Gateway later.
#
# Private instances can use the NAT Gateway
# to access the internet.

resource "aws_route_table" "private-rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.private_route_table_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-private-rt
      Name = "${local.common_name}-private-rt"
    }
  )
}


# ==================================================
# 9. CREATE DATABASE ROUTE TABLE
# ==================================================
# This route table will be associated with database subnets.
# We will configure the required routes later.
#
# The local route is automatically added by AWS.

resource "aws_route_table" "database-rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.database_route_table_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-database-rt
      Name = "${local.common_name}-database-rt"
    }
  )
}


# ==================================================
# 10. ASSOCIATE PUBLIC SUBNETS WITH PUBLIC ROUTE TABLE
# ==================================================
# Route Table Association connects a subnet
# with a specific Route Table.
#
# count creates one association for each public subnet.
# count.index selects the current public subnet.
#
# subnet_id      -> ID of the public subnet.
# route_table_id -> ID of the Public Route Table.

resource "aws_route_table_association" "public-rt-association" {
  count          = length(aws_subnet.public)  # Number of public subnets to associate with the Public Route Table.
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public-rt.id
}


# ==================================================
# 11. ASSOCIATE PRIVATE SUBNETS WITH PRIVATE ROUTE TABLE
# ==================================================
# Connect each private subnet with the Private Route Table.
#
# count creates one association for each private subnet.
# count.index selects the current private subnet.

resource "aws_route_table_association" "private-rt-association" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private-rt.id
}


# ==================================================
# 12. ASSOCIATE DATABASE SUBNETS WITH DATABASE ROUTE TABLE
# ==================================================
# Connect each database subnet with the Database Route Table.
#
# count creates one association for each database subnet.
# count.index selects the current database subnet.

resource "aws_route_table_association" "database-rt-association" {
  count          = length(aws_subnet.database)
  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database-rt.id
}


# ==================================================
# 13. ALLOCATE ELASTIC IP (EIP)
# ==================================================
# Elastic IP is a static public IPv4 address.
# It is used by the NAT Gateway for internet connectivity.
#
# domain = "vpc" specifies that this Elastic IP
# is allocated for use with VPC resources.

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(
    var.eip_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-nat-eip
      Name = "${local.common_name}-nat-eip"
    }
  )
}


# ==================================================
# 14. CREATE NAT GATEWAY
# ==================================================
# NAT Gateway allows instances in private subnets
# to access the internet without exposing them directly.
#
# NAT Gateway must be created inside a public subnet.
#
# allocation_id -> Associates the Elastic IP with NAT Gateway.
# subnet_id     -> Creates NAT Gateway in the first public subnet.
#
# depends_on ensures the Internet Gateway is created
# before Terraform creates the NAT Gateway.

resource "aws_nat_gateway" "nat-gw" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id # Create NAT Gateway in the first public subnet.

  tags = merge(
    var.nat_gateway_tags,
    local.common_tags,
    {
      # Example: roboshop-dev-nat-gw
      Name = "${local.common_name}-nat-gw"
    }
  )

  depends_on = [aws_internet_gateway.main] # Ensure the Internet Gateway is created before the NAT Gateway.
}


# ==================================================
# 15. CREATE PUBLIC ROUTE
# ==================================================
# Add a route to the Public Route Table.
#
# route_table_id:
# Specifies the Public Route Table.
#
# destination_cidr_block = "0.0.0.0/0"
# Represents all IPv4 destinations.
#
# gateway_id:
# Sends internet-bound traffic to the Internet Gateway.
#
# Traffic flow:
# Public EC2 -> Internet Gateway -> Internet

resource "aws_route" "pulic-route" {
  route_table_id         = aws_route_table.public-rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}


# ==================================================
# 16. CREATE PRIVATE ROUTE
# ==================================================
# Add a route to the Private Route Table.
#
# route_table_id:
# Specifies the Private Route Table.
#
# destination_cidr_block = "0.0.0.0/0"
# Represents all IPv4 destinations.
#
# nat_gateway_id:
# Sends internet-bound traffic to the NAT Gateway.
#
# Traffic flow:
# Private EC2 -> NAT Gateway -> Internet Gateway -> Internet

resource "aws_route" "private-route" {
  route_table_id         = aws_route_table.private-rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat-gw.id
}


# ==================================================
# 17. CREATE DATABASE ROUTE
# ==================================================
# Add a route to the Database Route Table.
#
# destination_cidr_block = "0.0.0.0/0"
# Sends all internet-bound IPv4 traffic to the NAT Gateway.
#
# This route is optional.
# Keep it only if database resources require outbound
# internet access, such as downloading updates.
#
# If the database subnet should remain isolated
# from the internet, do not add this default route.

resource "aws_route" "database-route" {
  route_table_id         = aws_route_table.database-rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat-gw.id
}
