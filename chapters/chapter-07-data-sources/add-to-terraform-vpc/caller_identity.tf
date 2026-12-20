# Read the AWS identity used by the provider; no AWS resource is created.
data "aws_caller_identity" "current" {}
output "account_id" {
  value = data.aws_caller_identity.current.account_id
}
output "user_arn" {
  value = data.aws_caller_identity.current.arn
}
