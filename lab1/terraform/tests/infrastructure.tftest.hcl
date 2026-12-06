# Simulated applies with a mocked AWS provider; no real AWS resources are created.
# Resolved IDs are needed to assert routing and security group relationships.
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

override_resource {
  target = module.security_groups.aws_security_group.public
  values = { id = "sg-01111111111111111" }
}

override_resource {
  target = module.security_groups.aws_security_group.private
  values = { id = "sg-02222222222222222" }
}

run "route_destinations_and_targets" {
  command = apply

  assert {
    condition = (
      output.routing_config.public_destination == "0.0.0.0/0" &&
      output.routing_config.public_gateway_id == output.internet_gateway_id &&
      output.routing_config.private_destination == "0.0.0.0/0" &&
      output.routing_config.private_nat_id == output.nat_gateway_id &&
      output.routing_config.public_subnet_id == output.public_subnet_id &&
      output.routing_config.private_subnet_id == output.private_subnet_id
    )
    error_message = "Public routes must use IGW, private routes must use NAT, and subnet associations must match."
  }
}

run "ssh_is_limited_to_operator_and_bastion" {
  command = apply

  assert {
    condition = (
      output.security_config.public_ssh_cidr == "203.0.113.10/32" &&
      output.security_config.public_ssh_from_port == 22 &&
      output.security_config.public_ssh_to_port == 22 &&
      output.security_config.private_ssh_from_port == 22 &&
      output.security_config.private_ssh_to_port == 22 &&
      output.security_config.private_ssh_source == output.public_security_group_id &&
      output.security_config.private_ssh_cidr == null &&
      output.public_security_group_id != output.private_security_group_id
    )
    error_message = "Public SSH must be limited to /32 and private SSH must reference the public EC2 security group."
  }
}

run "ec2_isolation_and_hardening" {
  command = apply

  assert {
    condition = (
      output.compute_config.public_subnet_id == output.public_subnet_id &&
      output.compute_config.private_subnet_id == output.private_subnet_id &&
      output.compute_config.public_has_public_ip &&
      !output.compute_config.private_has_public_ip &&
      output.compute_config.public_security_group_ids == toset([output.public_security_group_id]) &&
      output.compute_config.private_security_group_ids == toset([output.private_security_group_id]) &&
      output.compute_config.public_imdsv2 == "required" &&
      output.compute_config.private_imdsv2 == "required" &&
      output.compute_config.public_root_encrypted &&
      output.compute_config.private_root_encrypted &&
      output.compute_config.ami_id == "ami-0123456789abcdef0" &&
      output.compute_config.public_key_name == "nt548-lab1-key" &&
      output.compute_config.private_key_name == "nt548-lab1-key"
    )
    error_message = "EC2 placement, security groups, public IPs, IMDSv2, encrypted disks, AMI and key must match the design."
  }
}

run "reject_worldwide_ssh" {
  command = plan

  variables {
    allowed_ssh_cidr = "0.0.0.0/0"
  }

  expect_failures = [var.allowed_ssh_cidr]
}

run "reject_ipv6_ssh_input" {
  command = plan

  variables {
    allowed_ssh_cidr = "2001:db8::1/32"
  }

  expect_failures = [var.allowed_ssh_cidr]
}

run "reject_arm_instance_for_amd64_image" {
  command = plan

  variables {
    instance_type = "t4g.micro"
  }

  expect_failures = [var.instance_type]
}
