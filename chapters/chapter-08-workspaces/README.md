# Chapter 8 — See how workspaces isolate state

**Outcome:** Create a second Terraform workspace, observe its empty state and return safely to the existing environment **without deploying duplicate infrastructure**.

**Where to run:** Local terminal or AWS CloudShell, from the repository root. Do not run these commands inside an EC2 Session Manager shell.

## Prerequisites

The VPC/EC2 configuration is already initialised in `terraform-vpc/`. Confirm the intended AWS account and the workspace that owns your existing resources:

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# List available workspaces and mark the currently selected workspace.
terraform -chdir=terraform-vpc workspace list
# Save the original workspace name so you can return to the same state.
ORIGINAL_WORKSPACE="$(terraform -chdir=terraform-vpc workspace show)"
# Print the saved workspace name; retain it for the return step.
printf 'Original workspace: %s\n' "$ORIGINAL_WORKSPACE"
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
```

An ordinary workspace is a **separate Terraform state**, not a separate AWS account or a security boundary.

## Explore a new workspace

Keep the same terminal session and record the original workspace. If `dev` already exists (including if it is your original workspace), stop and choose another unused practice workspace name; use that name consistently in the following commands. If `dev` does not already exist:

```bash
# Create and select a new isolated state; do not apply its exploratory plan.
terraform -chdir=terraform-vpc workspace new dev
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Do not reuse a workspace with existing resources. In a genuinely new workspace, `state list` should be empty and the plan will propose creating resources from the configuration. **Do not apply this exploratory plan.**

Return to the original workspace:

```bash
# Switch to the stated workspace; verify state before continuing.
terraform -chdir=terraform-vpc workspace select "$ORIGINAL_WORKSPACE"
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
```

The original managed resources should reappear in state. If the new `dev` workspace is unused and empty, you may remove it from the original workspace after checking that it contains no resources and you created it solely for this exercise:

```bash
# Delete only the empty practice workspace; you must be in a different workspace.
terraform -chdir=terraform-vpc workspace delete dev
# Confirm the practice workspace no longer appears and the original is still selected.
terraform -chdir=terraform-vpc workspace list
```

Never use `-force` to delete a non-empty workspace.

## What to verify

Observe how the same `.tf` files produce different proposed actions because the selected state changed. Record the account, Region, workspace and backend together whenever troubleshooting a missing resource. Never apply to an unexpected or empty workspace just to “fix” an empty state.
