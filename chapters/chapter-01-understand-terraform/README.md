# Chapter 1 — Your first Terraform-managed AWS resource

**Outcome:** Create a test S3 bucket, confirm it exists in AWS, and remove it cleanly. This exercise is independent of the later VPC/EC2 environment.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

## Before you begin

**First-time setup:** [Install Terraform 1.10+, AWS CLI v2 and configure an AWS identity](../../docs/SETUP.md).

Use an AWS identity authorised to create and delete a test S3 bucket. Retain the generated bucket name and shell until cleanup; if reopening a terminal, set the same name rather than generating another one. Check the account:

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
```

The exercise uses `eu-west-2`. An S3 bucket name must be globally unique; choose a lower-case name with numbers and hyphens that no one else uses.

## Run the lab

From the repository root, choose **one bucket name** and use it consistently:

```bash
# Save a unique test bucket name using your account ID and a timestamp.
export BUCKET_NAME="my-terraform-lab-$(aws sts get-caller-identity --query Account --output text)-$(date +%s)"
# Initialise this Terraform root and its intended state backend; install dependencies.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket init
# Check formatting without altering the configuration.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket fmt -check
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -var="bucket_name=$BUCKET_NAME"
```

Confirm the plan proposes **one S3 bucket**, with the name you chose. Then:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket apply -var="bucket_name=$BUCKET_NAME"
# Verify the named bucket is reachable by this AWS identity; success may print nothing.
aws s3api head-bucket --bucket "$BUCKET_NAME" --region eu-west-2
# Read the name of the bucket managed by this lab from the applied state.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket output bucket_name
```

**Evidence:** Terraform reports the bucket creation, `head-bucket` exits successfully and the output matches your chosen name. A successful `head-bucket` may print nothing.

## Remove the bucket

The bucket must be empty before Terraform can destroy it. This exercise does not upload objects.

```bash
# Preview all resources Terraform would delete; stop if anything is outside the lab.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -destroy -var="bucket_name=$BUCKET_NAME"
# Delete resources managed by this state only after reviewing and confirming the destroy plan.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket destroy -var="bucket_name=$BUCKET_NAME"
```

Verify that Terraform reports **one destroyed** and no managed resources remain in this exercise:

```bash
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket state list
```

An empty list confirms the lab no longer manages the bucket. Check the exact bucket in S3 in your intended account. If the bucket is not empty, inspect its contents before deleting anything; never empty an unfamiliar bucket.

**If blocked:** Recheck identity, S3 permissions, Region, name uniqueness and whether the bucket contains objects. Continue with [Chapter 2: review plans](../chapter-02-plan-and-apply/README.md).
