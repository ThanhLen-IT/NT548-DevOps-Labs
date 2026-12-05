# All runs use a mocked AWS provider: these tests do not create AWS resources.
variables {
  allowed_ssh_cidr = "203.0.113.10/32"
}

mock_provider "aws" {
  override_during = plan

  mock_data "aws_availability_zones" {
    defaults = {
      names = ["ap-southeast-1a", "ap-southeast-1b"]
    }
  }

  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }
}

run "network_plan" {
  command = plan

  assert {
    condition = (
      output.network_config.public_subnet_cidr == "10.54.1.0/24" &&
      output.network_config.private_subnet_cidr == "10.54.2.0/24"
    )
    error_message = "The public/private subnets must be separate /24 networks inside the VPC."
  }

  assert {
    condition = (
      output.network_config.public_auto_assign_public_ip &&
      !output.network_config.private_auto_assign_public_ip
    )
    error_message = "Only the public subnet may auto-assign public IP addresses."
  }

  assert {
    condition = (
      output.network_config.default_sg_ingress_count == 0 &&
      output.network_config.default_sg_egress_count == 0 &&
      output.network_config.dns_support &&
      output.network_config.dns_hostnames
    )
    error_message = "The default SG must be closed and VPC DNS must remain enabled."
  }
}

run "custom_vpc_cidr" {
  command = plan

  variables {
    vpc_cidr = "10.88.0.0/16"
  }

  assert {
    condition = (
      output.network_config.public_subnet_cidr == "10.88.1.0/24" &&
      output.network_config.private_subnet_cidr == "10.88.2.0/24"
    )
    error_message = "Subnet CIDRs must follow the supplied VPC CIDR instead of hard-coded defaults."
  }
}

run "reject_wrong_network_size" {
  command = plan

  variables {
    vpc_cidr = "10.54.0.0/24"
  }

  expect_failures = [var.vpc_cidr]
}

run "reject_invalid_project_name" {
  command = plan

  variables {
    project_name = "INVALID NAME"
  }

  expect_failures = [var.project_name]
}
