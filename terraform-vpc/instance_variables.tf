# Input values parameterise this configuration; review the plan before changing them.
variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}
