# Export applied resource values for verification and references by the calling root.
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}
output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}
output "private_subnet_id" {
  description = "ID of the private subnet"
  value       = aws_subnet.private.id
}
