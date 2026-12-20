# Appendix B — Pre-change verification commands

**Where to run:** Local terminal or AWS CloudShell, from the repository root, with the intended existing backend and AWS identity. These checks inspect configuration and proposed changes without applying them.

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Show active AWS CLI configuration and credential source (masked values).
aws configure list
# Read the configured profile Region; compare it with any environment override.
aws configure get region
# Show the installed Terraform version; check it meets the lab requirement.
terraform -chdir=terraform-vpc version
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
# Check formatting without altering the configuration.
terraform -chdir=terraform-vpc fmt -check -recursive
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
# Preview all resources Terraform would delete; stop if anything is outside the lab.
terraform -chdir=terraform-vpc plan -destroy
# List changed and untracked files before committing.
git status --short
# Check unstaged changes for whitespace errors.
git diff --check
```

**Expected evidence:** correct account, Region and workspace; expected resource addresses; validation succeeds; every intended and destructive action is understood. Git diff checks report whitespace errors, if present. Stop rather than apply if anything unexpected appears.
