provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project   = var.project_name
      Course    = "NT548"
      Lab       = "Lab1"
      ManagedBy = "Terraform"
      Owner     = "nt548-nhom2"
    }
  }
}
