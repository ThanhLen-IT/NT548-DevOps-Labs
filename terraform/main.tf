data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

module "vpc" {
  source = "./modules/vpc"

  project_name      = var.project_name
  vpc_cidr          = var.vpc_cidr
  availability_zone = data.aws_availability_zones.available.names[0]
}

data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

data "aws_key_pair" "selected" {
  key_name = var.key_name
}

module "nat_gateway" {
  source = "./modules/nat-gateway"

  project_name     = var.project_name
  public_subnet_id = module.vpc.public_subnet_id

  # NAT creation must wait for the VPC's Internet Gateway attachment.
  depends_on = [module.vpc]
}

module "route_tables" {
  source = "./modules/route-tables"

  project_name        = var.project_name
  vpc_id              = module.vpc.vpc_id
  public_subnet_id    = module.vpc.public_subnet_id
  private_subnet_id   = module.vpc.private_subnet_id
  internet_gateway_id = module.vpc.internet_gateway_id
  nat_gateway_id      = module.nat_gateway.nat_gateway_id
}

module "security_groups" {
  source = "./modules/security-groups"

  project_name     = var.project_name
  vpc_id           = module.vpc.vpc_id
  allowed_ssh_cidr = var.allowed_ssh_cidr
}

module "ec2" {
  source = "./modules/ec2"

  project_name              = var.project_name
  ami_id                    = nonsensitive(data.aws_ssm_parameter.ubuntu_ami.value)
  key_name                  = data.aws_key_pair.selected.key_name
  instance_type             = var.instance_type
  public_subnet_id          = module.vpc.public_subnet_id
  private_subnet_id         = module.vpc.private_subnet_id
  public_security_group_id  = module.security_groups.public_security_group_id
  private_security_group_id = module.security_groups.private_security_group_id

  # Keep network paths and security rules ready before booting the instances.
  depends_on = [module.route_tables, module.security_groups]
}
