terraform {
  backend "s3" {
    bucket       = "devops-pulse-tfstate-447267488472-us-east-1"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
