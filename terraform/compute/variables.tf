variable "name_prefix" {
    type    = string
    default = "cloud-platform"
}

variable "vpc_id" {
    type = string
}

variable "subnets_by_az" {
    description = "Map of AZ => subnet ID (from the network module)"
    type        = map(string)
}

variable "nodes" {
    description = "Map of node name => { az, role }"
    type = map(object({
        az   = string
        role = string
    }))
}

variable "instance_type" {
    type    = string
    default = "t3.micro"
}

variable "public_key_path" {
    description = "Path to the SSH public key to install on nodes"
    type        = string
}
