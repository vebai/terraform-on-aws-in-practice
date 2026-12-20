# Chapter 4 — Deploy and inspect an AWS VPC

**Outcome:** Understand a VPC with a public subnet, private subnet, internet gateway and route tables; verify each resource in AWS.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

The working configuration lives in **`terraform-vpc/`** at the repository root. Later chapters extend and refactor this same configuration, so the current files may contain the EC2 instance and the `network` module as well as the VPC.

## Prerequisites

You need Terraform, the AWS CLI, an AWS identity authorised for VPC/EC2 operations and a deliberate choice of Region and Terraform backend. The default Region is `eu-west-2`. Check AWS quotas and your active account before incurring charges.

**Initialise before running workspace or live-state commands.** Follow [Choose the correct state backend](../../README.md#choose-the-correct-state-backend). The checked-in S3 backend is partial; a fresh local-state lab must temporarily disable that declaration in its own checkout before running init. Do not change an existing lab's backend.

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
```

If these checks fail because the backend is missing, stop and initialise the intended backend first. The backend-free validation described in the repository README is for configuration checks, not for a live plan.

## Inspect the network

Read `terraform-vpc/variables.tf` to locate the planned CIDRs:

- VPC: `10.0.0.0/16`
- Public subnet: `10.0.1.0/24`
- Private subnet: `10.0.2.0/24`

Find the network resource definitions in `terraform-vpc/` and, if present, `terraform-vpc/modules/network/`. Notice that the **public** route table has a `0.0.0.0/0` route to the internet gateway; the **private** route table has no internet-gateway default route.

## Plan and deploy only when intended

```bash
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Review the *entire* plan. On a new state, the cumulative configuration may propose more than the original eight networking resources. Do not proceed unless you intend to deploy all of them and have the right permissions.

```bash
# Only after inspecting and accepting the full plan:
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
```

## Verify the result

```bash
# Read the VPC identifier from the applied state.
terraform -chdir=terraform-vpc output vpc_id
# Read the public subnet identifier from the applied state.
terraform -chdir=terraform-vpc output public_subnet_id
# Read the private subnet identifier from the applied state.
terraform -chdir=terraform-vpc output private_subnet_id
```

If the VPC has been deployed:

```bash
# Capture the VPC ID from the current state for the AWS CLI checks.
VPC_ID="$(terraform -chdir=terraform-vpc output -raw vpc_id)"
# Read the actual VPC properties from AWS for comparison with Terraform.
aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --region eu-west-2
```

Expect the CIDR and VPC ID to match Terraform's outputs. To inspect the actual subnet IDs, CIDRs and route targets:

```bash
# List actual subnets for this VPC with their IDs, CIDRs and Availability Zones.
aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region eu-west-2 \
  --query 'Subnets[].{ID:SubnetId,CIDR:CidrBlock,AZ:AvailabilityZone}' --output table
# Inspect associated route tables and their route targets for this VPC.
aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region eu-west-2 \
  --query 'RouteTables[].{ID:RouteTableId,Routes:Routes,Associations:Associations}' --output json
```

Look for one public subnet associated with the route table containing the internet-gateway route and one private subnet associated with a table without that route. AWS also creates a main route table. Alternatively, inspect them in **AWS Console → VPC** with the correct Region selected.

**Keep the lab for Chapter 5.** If ending here, inspect `terraform -chdir=terraform-vpc plan -destroy` before destroying the environment.
