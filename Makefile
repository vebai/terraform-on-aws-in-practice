# Optional shortcuts. Initialise the intended Terraform backend before use.
# No target here applies, destroys, or force-unlocks resources.
.PHONY: validate plan clean-check

validate:
# Check formatting without editing files.
	terraform -chdir=terraform-vpc fmt -check -recursive
# Validate the initialised configuration without deploying.
	terraform -chdir=terraform-vpc validate

plan:
# Confirm which workspace this operation targets.
	terraform -chdir=terraform-vpc workspace show
# Preview resource changes without applying them.
	terraform -chdir=terraform-vpc plan

clean-check:
# Confirm which workspace this operation targets.
	terraform -chdir=terraform-vpc workspace show
# Preview deletions; this does not destroy resources.
	terraform -chdir=terraform-vpc plan -destroy
