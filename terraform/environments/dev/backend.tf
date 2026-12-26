terraform {
  backend "s3" {
    bucket       = "terraform-ecs-devsecops-933605931518-ap-southeast-2-2026"
    key          = "terraform-ecs-devsecops/dev/terraform.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
