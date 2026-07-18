output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "node_public_ips" {
  value = module.compute.node_public_ips
}

output "node_private_ips" {
  value = module.compute.node_private_ips
}

output "node_instance_ids" {
  value = module.compute.node_instance_ids
}

output "backup_bucket" {
  value = module.storage.backup_bucket
}

output "backup_access_key_id" {
  value = module.storage.backup_access_key_id

}
output "backup_secret_access_key" {
  value     = module.storage.backup_secret_access_key
  sensitive = true
}