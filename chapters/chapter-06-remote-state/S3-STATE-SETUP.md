# Chapter 6 — state bucket and remote state (London Region)

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Use the existing `terraform-vpc/` root for state operations. Do not run these commands inside an EC2 session. The backend bucket is **not** one of the disposable resources in the VPC state. Check your AWS identity and stop if the current state is missing or unexpected.

Choose your own globally unique state bucket name and store it securely:

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Set the AWS CLI Region for this shell to match the lab.
export AWS_REGION=eu-west-2
# Set your globally unique dedicated state bucket name; replace the placeholder.
export TF_STATE_BUCKET="choose-your-own-globally-unique-state-bucket"
# Create the dedicated lab bucket in London; this changes AWS.
aws s3api create-bucket \
  --bucket "$TF_STATE_BUCKET" \
  --region eu-west-2 \
  --create-bucket-configuration LocationConstraint=eu-west-2
# Enable versioning so previous state object versions are retained.
aws s3api put-bucket-versioning --bucket "$TF_STATE_BUCKET" \
  --versioning-configuration Status=Enabled
# Block all four forms of public access to the bucket.
aws s3api put-public-access-block --bucket "$TF_STATE_BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
# Set default server-side encryption for objects.
aws s3api put-bucket-encryption --bucket "$TF_STATE_BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
```

**Verify the bucket before migrating:** inspect the three protection settings.

```bash
# Check that versioning is Enabled.
aws s3api get-bucket-versioning --bucket "$TF_STATE_BUCKET"
# Confirm all four public-access blocking settings are true.
aws s3api get-public-access-block --bucket "$TF_STATE_BUCKET"
# Inspect the configured default encryption rule.
aws s3api get-bucket-encryption --bucket "$TF_STATE_BUCKET"
```

Expect `Enabled` versioning, all four public-access-block settings true and AES256 encryption. Stop if any check fails.

In your local copy, replace the partial `backend "s3" {}` declaration in `terraform-vpc/backend.tf` within its existing `terraform { }` block. If you commented the block out for local state, restore it. Do not add a second backend declaration to `versions.tf`. Replace the placeholder with your real bucket name:

```hcl
backend "s3" {
  bucket       = "replace-with-your-real-state-bucket"
  key          = "terraform-vpc/terraform.tfstate"
  region       = "eu-west-2"
  encrypt      = true
  use_lockfile = true
}
```

The key above matches the bundled Chapter 10 plan workflow in the default workspace. If you already use a different key or workspace, retain it and adjust the workflow to match. For a **fresh** remote-state lab without existing state, initialise with `terraform -chdir=terraform-vpc init`. For an existing local-state lab, back up the state before modifying the backend, then follow [Chapter 6 migration](README.md). Do not migrate an empty folder or overwrite populated remote state.

**Expected result:** after migration, the existing resource addresses still appear in state and the S3 state object is present at the intended key. For the default workspace and the example key:

```bash
# Check that the expected default-workspace state object exists without reading its contents.
aws s3api head-object --bucket "$TF_STATE_BUCKET" --key terraform-vpc/terraform.tfstate
```

For another workspace, check its workspace-specific state path; do not treat a missing default key as permission to create new infrastructure. Never share state contents, even for troubleshooting.

**Cleanup order:** destroy the managed lab first; verify the state is empty and no other workspace or workflow uses the bucket. A versioned bucket retains old state and lockfile versions even after ordinary object deletion. Only when this dedicated bucket is confirmed unused, inspect its versions and remove them through the S3 console before deleting the bucket. Do not empty a shared or unfamiliar bucket.
