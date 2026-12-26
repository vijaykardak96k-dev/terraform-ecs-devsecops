# Discover the existing default VPC
data "aws_vpc" "default" {
  default = true
}

# Discover default subnets in the default VPC
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

locals {
  ecr_repository_name = "${var.project_name}-${var.environment}"

  # ALB and target group names must be at most 32 characters.
  alb_name = "tf-ecs-devsecops-${var.environment}"

  cluster_name   = "${var.project_name}-${var.environment}"
  service_name   = "${var.project_name}-${var.environment}-service"
  task_family    = "${var.project_name}-${var.environment}"
  container_name = "nginx-website"
}

# ============================================
# ECR
# ============================================

module "ecr" {
  source = "../../modules/ecr"

  repository_name       = local.ecr_repository_name
  image_retention_count = 10
}

# ============================================
# IAM
# ============================================

module "iam" {
  source = "../../modules/iam"

  role_name = "${var.project_name}-${var.environment}-ecs-execution"
}

# ============================================
# APPLICATION LOAD BALANCER
# ============================================

module "alb" {
  source = "../../modules/alb"

  name              = local.alb_name
  vpc_id            = data.aws_vpc.default.id
  public_subnet_ids = data.aws_subnets.default.ids

  ingress_rules = [
    {
      description = "Public HTTP"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]
}

# ============================================
# ECS FARGATE
# ============================================

module "ecs" {
  source = "../../modules/ecs"

  cluster_name   = local.cluster_name
  service_name   = local.service_name
  task_family    = local.task_family
  container_name = local.container_name

  # Initial infrastructure deployment uses public Nginx.
  # deploy.yml will replace this with our ECR image.
  container_image = var.container_image

  container_port = 8080
  cpu            = var.container_cpu
  memory         = var.container_memory
  desired_count  = var.desired_count

  vpc_id                = data.aws_vpc.default.id
  subnet_ids            = data.aws_subnets.default.ids
  alb_security_group_id = module.alb.alb_security_group_id
  target_group_arn      = module.alb.target_group_arn
  execution_role_arn    = module.iam.execution_role_arn
}

