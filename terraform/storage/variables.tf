variable "name_prefix" {
  type    = string
  default = "cloud-platform"
}
variable "backup_bucket_name" {
  type = string
}
variable "backup_retention_days" {
  type    = number
  default = 10
}