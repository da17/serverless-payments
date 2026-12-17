# Versions are in versions.tf, the state backend in backend.tf, inputs in variables.tf.

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "payments"
      Env       = var.env
      ManagedBy = "terraform"
    }
  }
}

# Phase 1 deploys one free resource to prove the pipeline works end to end.
# Phase 2 replaces this with the payment APImodules.
resource "aws_ssm_parameter" "stack_marker" {
  name  = "/payments/${var.env}/stack-marker"
  type  = "String"
  value = "deployed-by-github-actions"
}

output "stack_marker" {
  value = aws_ssm_parameter.stack_marker.name
}
