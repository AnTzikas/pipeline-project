variable "name_prefix" {
    description = "Prefix for resource names/tags"
    type        = string
    default     = "cloud-platform"
}

variable "vpc_cidr" {
    description = "CIDR block ofr the VPC"
    type        = string
}

variable "public_subnets" {
    description = "Map of availability zone => public subnet CIDR"
    type        = map(string)
}