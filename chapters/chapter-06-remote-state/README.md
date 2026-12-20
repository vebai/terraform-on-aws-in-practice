# Chapter 6 — Store Terraform state in S3 and test locking

**Outcome:** Move an existing lab's state into a protected, versioned S3 bucket and understand why a second operation cannot safely write the same state at the same time.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

## Before touching state

You must know which **Terraform root, AWS account, Region and workspace** currently manage your lab. Use `terraform-vpc/`, not a fresh copy. Do not migrate state until you have confirmed that the existing state contains the resources you expect.

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
```

If `state list` is empty when you expect deployed resources, stop; locate the correct backend instead of applying a new configuration.

## Create a dedicated backend bucket

Choose a **new, globally unique name** for remote state, different from the Chapter 1 test bucket or the Chapter 11 import bucket. The detailed AWS CLI setup, including versioning, encryption and public-access blocking, is in [S3 State Setup](S3-STATE-SETUP.md).

Before migration confirm:

- The bucket belongs to the intended AWS account and is in `eu-west-2`.
- S3 versioning, default encryption and Block Public Access are enabled.
- The backend configuration uses the correct bucket, key, Region and `use_lockfile = true`.
- Your IAM identity can access the state object and create/delete the associated `.tflock` object.

## Back up, initialise and migrate

From the repository root in your local terminal, preserve a restricted copy of the existing state **outside the repository**. Choose a new backup name if this file already exists:

```bash
# Restrict permissions on newly created files to your user.
umask 077
# Write a private state backup outside Git; state may include sensitive information.
terraform -chdir=terraform-vpc state pull > "$HOME/terraform-state-before-migration.tfstate"
# Ensure only your user can read or write the state backup.
chmod 600 "$HOME/terraform-state-before-migration.tfstate"
```

For a local-state lab, restore the partial S3 declaration in `terraform-vpc/backend.tf` and configure the dedicated bucket and key using [S3 State Setup](S3-STATE-SETUP.md). Keep exactly one backend declaration (do not add a second one to `versions.tf`). Migrate **that same state** using the configured backend, not a fresh working directory. If your state already lives in the correct S3 bucket, skip the first command below and run the two verification commands only:

```bash
# Migrate state to the newly configured backend; read and confirm the migration prompt.
terraform -chdir=terraform-vpc init -migrate-state
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Expect the managed resources still to be listed, and no unexpected replacement or duplicate creation. Do not overwrite an existing populated state object.

## Observe a lock conflict

Use two local terminal tabs, both at the repository root with the same AWS identity, backend and workspace. Ensure no other operation is running.

**Terminal A:** open Terraform's interactive expression console; it holds the state lock. Leave it open at its prompt.

```bash
# Open Terraform expression console and hold the state lock until you exit.
terraform -chdir=terraform-vpc console
```

**Terminal B:** attempt a plan with a short lock wait.

```bash
# Attempt to acquire the same state lock for up to five seconds; expect a lock error.
terraform -chdir=terraform-vpc plan -lock-timeout=5s
```

Expect a lock-acquisition error while Terminal A holds the lock. In Terminal A, type `exit` at the Terraform console prompt to release it (not in the shell). Then retry the normal plan in Terminal B:

```bash
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

The plan should now run normally. Do not use `-lock=false` or force-unlock to bypass an active operation.

**Clean up:** Destroy the managed lab first. Delete the separately provisioned backend bucket, versions and lock objects only after confirming that no state or workflow still needs them. More detail: [Chapter 12 cleanup](../chapter-12-capstone/README.md).
