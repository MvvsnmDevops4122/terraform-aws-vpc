
# ==================================================
# MANDATORY VARIABLES
# ==================================================

# Project name (Example: roboshop)
variable "project" {
  type = string
}

# Environment name (Example: dev, prod)
variable "environment" {
  type = string
}


# ==================================================
# VPC VARIABLES
# ==================================================

# CIDR block for the VPC.
# Default: 10.0.0.0/16
variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

# Additional tags for the VPC.
# Default: Empty map.
variable "vpc_tags" {
  type    = map
  default = {}
}


# ==================================================
# INTERNET GATEWAY VARIABLES
# ==================================================

# Additional tags for the Internet Gateway.
variable "igw_tags" {
  type    = map
  default = {}
}


# ==================================================
# PUBLIC SUBNET VARIABLES
# ==================================================

# CIDR blocks for public subnets.
# Creates two public subnets by default.
variable "public_subnet_cidr" {
  type    = list
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

# Additional tags for public subnets.
variable "public_subnet_tags" {
  type    = map
  default = {}
}


# ==================================================
# PRIVATE SUBNET VARIABLES
# ==================================================

# CIDR blocks for private subnets.
# Creates two private subnets by default.
variable "private_subnet_cidr" {
  type    = list
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}

# Additional tags for private subnets.
variable "private_subnet_tags" {
  type    = map
  default = {}
}


# ==================================================
# DATABASE SUBNET VARIABLES
# ==================================================

# CIDR blocks for database subnets.
# Creates two database subnets by default.
variable "database_subnet_cidr" {
  type    = list
  default = ["10.0.21.0/24", "10.0.22.0/24"]
}

# Additional tags for database subnets.
variable "database_subnet_tags" {
  type    = map
  default = {}
}


# ==================================================
# ROUTE TABLE TAG VARIABLES
# ==================================================

# Additional tags for the Public Route Table.
variable "public_route_table_tags" {
  type    = map
  default = {}
}

# Additional tags for the Private Route Table.
variable "private_route_table_tags" {
  type    = map
  default = {}
}

# Additional tags for the Database Route Table.
variable "database_route_table_tags" {
  type    = map
  default = {}
}


# ==================================================
# ELASTIC IP VARIABLES
# ==================================================

# Additional tags for the Elastic IP.
variable "eip_tags" {
  type    = map
  default = {}
}


# ==================================================
# NAT GATEWAY VARIABLES
# ==================================================

# Additional tags for the NAT Gateway.
variable "nat_gateway_tags" {
  type    = map
  default = {}
}



# --------------------------------------------------
# VPC PEERING REQUIRED
# --------------------------------------------------
# Controls whether VPC peering should be created.
# true  = Create VPC peering
# false = Do not create VPC peering

variable "is_vpc_peering_required" {
  type    = bool
  default = false
}


# --------------------------------------------------
# VPC PEERING TAGS
# --------------------------------------------------
# Allows users to provide custom tags for the
# VPC peering connection.

variable "vpc_peering_tags" {
  type    = map
  default = {}
}
