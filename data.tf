
# --------------------------------------------------
# AWS AVAILABILITY ZONES
# --------------------------------------------------
# Retrieves the list of Availability Zones available
# in the current AWS Region.
#
# state = "available" means only currently available
# Availability Zones are retrieved.

data "aws_availability_zones" "available" {
  state = "available"
}


# --------------------------------------------------
# DEFAULT VPC
# --------------------------------------------------
# Retrieves information about the existing Default VPC
# in the current AWS Region.
#
# default = true identifies the Default VPC.

data "aws_vpc" "default" {
  default = true
}


# --------------------------------------------------
# DEFAULT VPC MAIN ROUTE TABLE
# --------------------------------------------------
# Retrieves the main route table associated with
# the Default VPC.
#
# association.main = true identifies the main
# route table of the specified VPC.

data "aws_route_table" "default" {
  vpc_id = data.aws_vpc.default.id

  filter {
    name   = "association.main"
    values = ["true"]
  }
}
