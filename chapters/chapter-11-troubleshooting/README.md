# Chapter 11 — Diagnose drift and import an existing resource

**Outcome:** Distinguish real AWS changes from Terraform configuration, restore intended values and adopt an unmanaged test S3 bucket safely.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

Work against the **existing** `terraform-vpc/` state, account and `eu-west-2` Region. Do not use a new state for resources already deployed by Terraform.

## Exercise A — Find and repair tag drift

Prerequisite: The EC2 instance from Chapter 5 is running and managed in the current state.

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# Capture the managed EC2 instance ID from Terraform output.
INSTANCE_ID="$(terraform -chdir=terraform-vpc output -raw instance_id)"
# Read the current instance properties/tags from AWS, not Terraform state.
aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region eu-west-2 \
  --query 'Reservations[0].Instances[0].Tags' --output table
```

Record the existing tag value before the drill. If your configuration uses a value other than `dev`, adapt the two values in this exercise accordingly. For an intentional failure drill, change only the lab instance's `Environment` tag from the expected `dev` to `prod`:

```bash
# Deliberately change only the selected lab instance tag outside Terraform.
aws ec2 create-tags --resources "$INSTANCE_ID" --region eu-west-2 \
  --tags Key=Environment,Value=prod
# Compare state with observed AWS values without proposing configuration-driven repairs.
terraform -chdir=terraform-vpc plan -refresh-only
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

**Observe:** `plan -refresh-only` highlights the actual remote change. A normal plan should propose an in-place update returning the tag from `prod` to the value declared in Terraform. Check that there is **no instance replacement**.

If the declared `dev` value is correct, apply the reviewed normal plan:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Verify the tag using the same read-only query:

```bash
# Read the current instance properties/tags from AWS, not Terraform state.
aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region eu-west-2 \
  --query 'Reservations[0].Instances[0].Tags[?Key==`Environment`].Value' --output text
```

Expect `dev` (or your actual declared value), and confirm the preceding plan reports no changes. Avoid `apply -refresh-only` here: it accepts observed values into state but does not restore AWS to the declared configuration.

## Exercise B — Import a separate existing S3 bucket

Use a **new empty test bucket**; never use the Terraform remote-state bucket. Choose a globally unique name in your own account:

```bash
# Choose a new globally unique import test bucket; keep this name until cleanup.
export IMPORT_BUCKET="terraform-import-lab-$(aws sts get-caller-identity --query Account --output text)-$(date +%s)"
# Create the dedicated lab bucket in London; this changes AWS.
aws s3api create-bucket --bucket "$IMPORT_BUCKET" --region eu-west-2 \
  --create-bucket-configuration LocationConstraint=eu-west-2
# Verify the named bucket is reachable by this AWS identity; success may print nothing.
aws s3api head-bucket --bucket "$IMPORT_BUCKET" --region eu-west-2
```

Add a temporary file `terraform-vpc/chapter11-import.tf` containing the following configuration (the bucket name is supplied from an environment variable, not hard-coded):

```hcl
variable "import_bucket_name" {
  type = string
}

resource "aws_s3_bucket" "existing" {
  bucket = var.import_bucket_name
}

import {
  to = aws_s3_bucket.existing
  id = var.import_bucket_name
}
```

Make the variable available to Terraform:

```bash
# Pass the existing bucket name into the Terraform import configuration.
export TF_VAR_import_bucket_name="$IMPORT_BUCKET"
# Format the Terraform configuration in place.
terraform -chdir=terraform-vpc fmt
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

The plan should show an **import of `aws_s3_bucket.existing`**, not a creation of another bucket. If the imported test bucket exists but the import has not been applied, it is not in Terraform state yet; clean it up separately only after confirming its identity, contents and lack of other users. Inspect *all* other planned changes before applying. Apply only if import and any updates are intentional:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Inspect the recorded attributes of this specific managed resource.
terraform -chdir=terraform-vpc state show aws_s3_bucket.existing
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

**Verify:** The imported resource shows the correct bucket ID and the final plan is clean. The import block is a record of the import; if you remove it later, keep the resource configuration while Terraform still manages the bucket. Never remove a managed resource from configuration casually: doing so may produce a destroy plan.

## Safe recovery and cleanup

If you need to stop midway, preserve the current state and inspect `terraform state list` before further changes. Do not edit the state file by hand, force-unlock an active operation or import the same AWS object into two resource addresses.

At the end of the entire cumulative lab, destroy the managed resources **while `chapter11-import.tf` is still present**, so the imported test bucket is included in the reviewed destroy plan. Keep `TF_VAR_import_bucket_name` set to the same value when planning and destroying. Only after the bucket is removed and state is empty should you delete that temporary `.tf` file. The versioned S3 backend bucket is a separate cleanup task.
