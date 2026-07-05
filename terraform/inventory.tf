resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory/hosts.ini"
  file_permission = "0644"

  content = templatefile("${path.module}/templates/inventory.tmpl", {
    nodes        = local.nodes
    private_ips  = module.compute.node_private_ips
    instance_ids = module.compute.node_instance_ids
  })
}