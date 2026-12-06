output "public_instance_id" {
  value = aws_instance.public.id
}

output "private_instance_id" {
  value = aws_instance.private.id
}

output "public_instance_ip" {
  value = aws_instance.public.public_ip
}

output "private_instance_ip" {
  value = aws_instance.private.private_ip
}

output "compute_config" {
  value = {
    public_subnet_id           = aws_instance.public.subnet_id
    private_subnet_id          = aws_instance.private.subnet_id
    public_has_public_ip       = aws_instance.public.associate_public_ip_address
    private_has_public_ip      = aws_instance.private.associate_public_ip_address
    public_security_group_ids  = aws_instance.public.vpc_security_group_ids
    private_security_group_ids = aws_instance.private.vpc_security_group_ids
    public_imdsv2              = aws_instance.public.metadata_options[0].http_tokens
    private_imdsv2             = aws_instance.private.metadata_options[0].http_tokens
    public_root_encrypted      = aws_instance.public.root_block_device[0].encrypted
    private_root_encrypted     = aws_instance.private.root_block_device[0].encrypted
    public_key_name            = aws_instance.public.key_name
    private_key_name           = aws_instance.private.key_name
    ami_id                     = aws_instance.public.ami
  }
}
