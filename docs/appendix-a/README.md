# Appendix A — Terraform command reference

**Where to run:** Local terminal or AWS CloudShell, in the intended initialised Terraform root (e.g. `terraform-vpc/`), not inside SSM. This is a reference list, **not a script to execute from top to bottom**. Apply/destroy and workspace selection require a reviewed plan and explicit intent. Save state backups outside Git.

```bash
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
# Initialise this Terraform root and its intended state backend; install dependencies.
terraform init
# Format the Terraform configuration in place.
terraform fmt
# Check formatting without altering the configuration.
terraform fmt -check
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform plan
# Save the proposed plan for inspection and later application; the file may contain sensitive values.
terraform plan -out=reviewed.tfplan
# Display the exact saved plan, including all adds, updates, replacements and deletions.
terraform show reviewed.tfplan
# Execute the previously reviewed saved plan; no second approval prompt is expected.
terraform apply reviewed.tfplan
# Display outputs from the last applied state.
terraform output
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform state list
# Inspect the recorded attributes of this specific managed resource.
terraform state show aws_instance.main
# Restrict newly created files to your user; choose a new backup filename.
umask 077
# Write a private state backup outside Git; state may include sensitive information.
terraform state pull > "$HOME/terraform-reference-backup.tfstate"
# List available workspaces and mark the currently selected workspace.
terraform workspace list
# Display the active workspace; confirm it owns the state you intend to use.
terraform workspace show
# Example: switch to default only if that is the intended workspace.
terraform workspace select default
# Compare state with observed AWS values without proposing configuration-driven repairs.
terraform plan -refresh-only
# Preview all resources Terraform would delete; stop if anything is outside the lab.
terraform plan -destroy
# Delete resources managed by this state only after reviewing and confirming the destroy plan.
terraform destroy
```
