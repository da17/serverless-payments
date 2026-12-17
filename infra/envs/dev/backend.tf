terraform {
  # Partial configuration: the bucket name is passed in at init time
  # (-backend-config="bucket=..."), so your account ID is not in the repo.
  backend "s3" {
    key          = "envs/dev/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true # native s3 locking, Terraform 1.10+
  }
}
