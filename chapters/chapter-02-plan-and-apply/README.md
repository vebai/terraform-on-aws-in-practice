# Chapter 2 — Inspect and approve Terraform changes

**Outcome:** Understand what Terraform intends to change *before* AWS is modified. You will compare an ordinary plan, a saved plan and the actual state.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

## Starting state

Use the S3 exercise from [Chapter 1](../chapter-01-understand-terraform/README.md), or an existing, correctly initialised `terraform-vpc/` deployment. The S3 exercise is the safer choice for first practice.

If you destroyed Chapter 1's bucket, choose a fresh globally unique name for this exercise. If you retained it, use that exact bucket name and the same local state. The commands below are specifically for the S3 example; substitute your own bucket name before running them.

```bash
# Set the actual chosen S3 bucket name; replace this placeholder.
export BUCKET_NAME="your-existing-chapter-1-test-bucket"
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Initialise this Terraform root and its intended state backend; install dependencies.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket init
# Check formatting without altering the configuration.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket fmt -check
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket validate
```

## Compare a plan with the state

```bash
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -var="bucket_name=$BUCKET_NAME"
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket state list
```

If the bucket has not yet been created, the plan should propose adding it. If it already exists *in this Terraform state* and matches configuration, expect no changes. A bucket existing in AWS but **not in this state** is not automatically managed by Terraform.

## Save and review a plan

```bash
# Save the proposed plan for inspection and later application; the file may contain sensitive values.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -var="bucket_name=$BUCKET_NAME" -out=reviewed.tfplan
# Display the exact saved plan, including all adds, updates, replacements and deletions.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket show reviewed.tfplan
```

Read the resource name, action (`+`, `~` or `-`), Region and any replacements. Apply the saved plan **only if the proposed change is the one you intend**:

```bash
# Execute the previously reviewed saved plan; no second approval prompt is expected.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket apply reviewed.tfplan
```

Verify:

```bash
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=chapters/chapter-01-understand-terraform/first-s3-bucket plan -var="bucket_name=$BUCKET_NAME"
```

A clean plan reports no changes. Applying a saved plan normally skips a second interactive approval, so the inspection above is essential. Saved plans can contain sensitive values; keep them out of Git and delete the local `reviewed.tfplan` after this exercise. Clean up the S3 bucket using the Chapter 1 destroy procedure when finished.

**Troubleshooting:** If a saved plan is stale, stop and generate a new one; do not reuse it after the configuration or state has changed.
