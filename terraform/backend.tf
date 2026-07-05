terraform {
  backend "s3" {
    bucket       = "cloud-platform-tfstate-957592002367"
    key          = "cloud-platform/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}