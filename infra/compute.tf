resource "aws_instance" "ecs" {
  ami                         = data.aws_ssm_parameter.ecs_optimized_ami.value
  instance_type               = var.ecs_instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.ecs_instance.id]
  iam_instance_profile        = aws_iam_instance_profile.ecs_instance.name
  associate_public_ip_address = true

  user_data = <<-EOF
    #!/bin/bash
    set -eux
    cat >> /etc/ecs/ecs.config <<'ECSCONFIG'
    ECS_CLUSTER=${local.ecs_cluster_name}
    ECS_LOGLEVEL=info
    ECS_ENABLE_CONTAINER_METADATA=true
    ECSCONFIG
    systemctl enable ecs
    systemctl restart ecs
  EOF

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  tags = {
    Name = "${var.project_name}-ecs-container-instance"
    Role = "ecs-container-instance"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ecs_instance,
    aws_iam_role_policy_attachment.ecs_instance_ssm,
    aws_route_table_association.public
  ]
}
