# First S3 bucket — complete standalone exercise

**Where to run:** Local terminal or AWS CloudShell, from the repository root. This standalone project has its own state.

The `main.tf` file in this directory creates one AWS S3 bucket, parameterised by `bucket_name`, and prints its name. It uses `eu-west-2` by default.

## Run from the repository root

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Save a unique test bucket name using your account ID and a timestamp.
export BUCKET_NAME="my-terraform-lab-$(aws sts get-caller-identity --query Account --output text)-$(date +%s)"
# Initialise this Terraform root and its intended state backend; install dependencies.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket init
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -var="bucket_name=$BUCKET_NAME"
```

Check that only one S3 bucket would be created. Apply the reviewed plan and verify:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket apply -var="bucket_name=$BUCKET_NAME"
# Verify the named bucket is reachable by this AWS identity; success may print nothing.
aws s3api head-bucket --bucket "$BUCKET_NAME" --region eu-west-2
```

A successful `head-bucket` commonly produces no terminal output. Verify the exact bucket in the AWS S3 console as an alternative.

**Expected result:** The Terraform output and S3 bucket name agree. No uploads are part of this lab. Keep the same bucket name until cleanup.

## Clean up

```bash
# Preview all resources Terraform would delete; stop if anything is outside the lab.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -destroy -var="bucket_name=$BUCKET_NAME"
# Delete resources managed by this state only after reviewing and confirming the destroy plan.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket destroy -var="bucket_name=$BUCKET_NAME"
```

After destruction, confirm the dedicated state is empty with `terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket state list`. The bucket must be empty. Do not use this lab directory to manage the separate Terraform remote-state bucket. See the [full Chapter 1 walkthrough](../README.md).
