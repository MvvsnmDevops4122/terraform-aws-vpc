
# --------------------------------------------------
# VPC PEERING CONNECTION
# --------------------------------------------------
# Creates a peering connection between:
# Requester  : roboshop-dev VPC
# Accepter   : Default VPC
#
# Creates the peering connection only when
# is_vpc_peering_required is true.


resource "aws_vpc_peering_connection" "vpc_peering" {
  count = var.is_vpc_peering_required ? 1 : 0

  peer_vpc_id = data.aws_vpc.default.id # Accepter VPC ID (Default VPC)
  vpc_id      = aws_vpc.main.id         # Requester VPC ID (roboshop-dev)

  auto_accept = true # Automatically accepts the peering request

  # Enable DNS resolution between the two VPCs.
  accepter {
    allow_remote_vpc_dns_resolution = true
  }

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  # Merge common peering tags with the Name tag.
  # Example: roboshop-dev-to-default
  tags = merge(
    var.vpc_peering_tags,
    {
      Name = "${local.common_name}-to-default"
    }
  )
}



# --------------------------------------------------
# PUBLIC ROUTE TABLE - VPC PEERING
# --------------------------------------------------
# Add a route in the public route table of roboshop-dev VPC.
# Allows resources in the public subnet of roboshop-dev
# to communicate with resources in the Default VPC.
#
# Destination : Default VPC CIDR
# Target      : VPC Peering Connection

resource "aws_route" "public-route-peering" {
  count = var.is_vpc_peering_required ? 1 : 0

  route_table_id         = aws_route_table.public-rt.id
  destination_cidr_block = data.aws_vpc.default.cidr_block # Destination CIDR block of the Default VPC.

  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_peering[count.index].id
}



# --------------------------------------------------
# PRIVATE ROUTE TABLE - VPC PEERING
# --------------------------------------------------
# Add a route in the private route table of roboshop-dev VPC.
# Allows resources in the private subnet of roboshop-dev
# to communicate with resources in the Default VPC.

resource "aws_route" "private-route-peering" {
  count = var.is_vpc_peering_required ? 1 : 0

  route_table_id         = aws_route_table.private-rt.id
  destination_cidr_block = data.aws_vpc.default.cidr_block

  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_peering[count.index].id
}



# --------------------------------------------------
# DATABASE ROUTE TABLE - VPC PEERING
# --------------------------------------------------
# Add a route in the database route table of roboshop-dev VPC.
# Allows resources in the database subnet of roboshop-dev
# to communicate with resources in the Default VPC.

resource "aws_route" "database-route-peering" {
  count = var.is_vpc_peering_required ? 1 : 0

  route_table_id         = aws_route_table.database-rt.id
  destination_cidr_block = data.aws_vpc.default.cidr_block

  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_peering[count.index].id
}



# --------------------------------------------------
# DEFAULT VPC ROUTE TABLE - VPC PEERING
# --------------------------------------------------
# Add a route in the default route table of the Default VPC.
# Allows resources in the Default VPC to communicate
# with resources in the roboshop-dev VPC.
#
# Destination : roboshop-dev VPC CIDR
# Target      : VPC Peering Connection

resource "aws_route" "default-route-peering" {
  count = var.is_vpc_peering_required ? 1 : 0

  route_table_id         = data.aws_route_table.default.id
  destination_cidr_block = var.vpc_cidr

  vpc_peering_connection_id = aws_vpc_peering_connection.vpc_peering[count.index].id
}
