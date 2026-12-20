# Read the available AZ names for the selected AWS Region.
data "aws_availability_zones" "available" {
  state = "available"
}

# Instantiate the network module with root input values and an available AZ.
module "network" {
  source              = "./modules/network"
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  availability_zone   = data.aws_availability_zones.available.names[0]
  environment         = var.environment
}
