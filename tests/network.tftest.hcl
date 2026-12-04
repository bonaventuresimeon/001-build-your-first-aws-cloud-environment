mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b"]
    }
  }
}

run "builds_a_two_az_network_baseline" {
  command = plan

  variables {
    aws_region   = "us-east-1"
    aws_profile  = ""
    project_name = "capstone001"
    environment  = "lab"
    vpc_cidr     = "10.20.0.0/16"
  }

  assert {
    condition     = aws_vpc.main.cidr_block == "10.20.0.0/16"
    error_message = "The VPC must use the configured CIDR."
  }

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "The lab must create two public and two private subnets."
  }

  assert {
    condition     = length(aws_route_table_association.public) == 2 && length(aws_route_table_association.private) == 2
    error_message = "Every subnet must be associated with the correct route table."
  }

  assert {
    condition     = aws_route.public_internet.destination_cidr_block == "0.0.0.0/0"
    error_message = "The public route must target IPv4 internet destinations."
  }

  assert {
    condition     = length(aws_security_group.baseline.ingress) == 0
    error_message = "The baseline security group must not allow inbound traffic."
  }

  assert {
    condition     = aws_subnet.public[0].map_public_ip_on_launch == false && aws_subnet.private[0].map_public_ip_on_launch == false
    error_message = "Subnets must not automatically assign public IPv4 addresses."
  }
}
