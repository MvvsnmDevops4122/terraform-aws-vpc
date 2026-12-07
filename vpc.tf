resource "aws_vpc" "main" {
  cidr_block       = var.vpc_cidr
  instance_tenancy = "default"
  enable_dns_hostnames = true

  tags = merge(
  var.vpc_tags,
  local.common_tags,
  {
    Name = local.common_name
  }
 )
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id #attach the IGW to the VPC

  tags = merge(
  var.igw_tags,
  local.common_tags,
  {
    Name = local.common_name
  }
 )
}

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidr)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.public_subnet_cidr[count.index]
  availability_zone = local.azs_names[count.index]
  map_public_ip_on_launch = true

  tags = merge(
  var.public_subnet_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-public-${split("-", local.azs_names[count.index])[2]}"  #roboshop-dev-public-1a

  }
 )
}

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidr)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.private_subnet_cidr[count.index]
  availability_zone = local.azs_names[count.index]
  

  tags = merge(
  var.private_subnet_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-private-${split("-", local.azs_names[count.index])[2]}"  #roboshop-dev-private-1a

  }
 )
}

resource "aws_subnet" "database" {
  count = length(var.database_subnet_cidr)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.database_subnet_cidr[count.index]
  availability_zone = local.azs_names[count.index]
  

  tags = merge(
  var.database_subnet_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-database-${split("-", local.azs_names[count.index])[2]}"  #roboshop-dev-database-1a

  }
 )
}

resource "aws_db_subnet_group" "default" {
  name       = local.common_name
  subnet_ids = aws_subnet.database[*].id

  tags = local.common_tags
}

resource "aws_route_table" "public-rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(
  var.public_route_table_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-public-rt"  #roboshop-dev-public-rt

  }
 )
}

resource "aws_route_table" "private-rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(
  var.private_route_table_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-private-rt"  #roboshop-dev-private-rt

  }
 )
}

resource "aws_route_table" "database-rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(
  var.database_route_table_tags,
  local.common_tags,
  {
    Name = "${local.common_name}-database-rt"  #roboshop-dev-database-rt

  }
 )
}

resource "aws_route_table_association" "public-rt-association" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public-rt.id
}

resource "aws_route_table_association" "private-rt-association" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private-rt.id
}

resource "aws_route_table_association" "database-rt-association" {
  count          = length(aws_subnet.database)
  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database-rt.id
}

resource "aws_eip" "nat" {
  domain   = "vpc"

  tags = merge(
  var.eip_tags, 
  local.common_tags,
  {
    Name = "${local.common_name}-nat-eip"  #roboshop-dev-nat-eip

  }
 )
}

resource "aws_nat_gateway" "nat-gw" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(
  var.nat_gateway_tags, 
  local.common_tags,
  {
    Name = "${local.common_name}-nat-gw"  #roboshop-dev-nat-gw

  }
 )

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.main]
}


resource "aws_route" "pulic-route" {
  route_table_id            = aws_route_table.public-rt.id
  destination_cidr_block    = "0.0.0.0/0"
  gateway_id                = aws_internet_gateway.main.id
}

resource "aws_route" "private-route" {
  route_table_id            = aws_route_table.private-rt.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id               = aws_nat_gateway.nat-gw.id
}

resource "aws_route" "database-route" {
  route_table_id            = aws_route_table.database-rt.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id            = aws_nat_gateway.nat-gw.id
}

