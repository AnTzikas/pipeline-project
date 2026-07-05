output "node_public_ips" {
    value = { for k, i in aws_instance.node : k => i.public_ip }
}

output "node_private_ips" {
    value = { for k, i in aws_instance.node : k => i.private_ip }
}

output "ami_id" {
    value = data.aws_ami.ubuntu.id
}

output "node_instance_ids" {
    value = { for k, i in aws_instance.node : k => i.id }
}