# Export applied resource values for verification and references by the calling root.
output "vpc_id" {
  value = module.network.vpc_id
}
output "public_subnet_id" {
  value = module.network.public_subnet_id
}
output "private_subnet_id" {
  value = module.network.private_subnet_id
}
