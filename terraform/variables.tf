variable "aws_region" {
    description = "AWS region for all resources"
    type        = string
    default     = "eu-north-1"
}

variable "public_key_path" {
    description = "Path to the SSH public key installed on nodes"
    type        = string
    default     = "~/.ssh/cloud-platform.pub"
}
