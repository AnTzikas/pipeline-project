output "vpc_id" {
    value = aws_vpc.this.id
}

output "public_subnet_ids" {
    value = [for s in aws_subnet.public : s.id]
}

output "public_subnet_by_az" {
    description = "AZ => subnet ID, for placing instances later"
    value       = { for az, s in aws_subnet.public : az => s.id }
}