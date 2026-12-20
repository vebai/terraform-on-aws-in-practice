# Chapter 12 — Change, break, diagnose and recover an AWS environment

**Outcome:** Make one planned configuration change, deliberately interrupt HTTP access to an EC2 web server, confirm the independent management path still works, restore access and verify a clean state.

**Where to run:** Local terminal or AWS CloudShell, from the repository root, unless a block is explicitly labelled **Inside the EC2 instance (SSM session)**. Return to the local terminal before running Terraform or AWS CLI again.

This exercise continues the **same** `terraform-vpc/` VPC, EC2 instance, module and Terraform state used earlier. It does not create a parallel environment.

## Preconditions — verify before breaking anything

Run from your MacBook terminal or AWS CloudShell, **at the repository root**. Ensure the instance is running and the active workspace and backend are the ones that created it:

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Display the active workspace; confirm it owns the state you intend to use.
terraform -chdir=terraform-vpc workspace show
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Expect a clean plan before starting. If Terraform proposes to create the environment because state is empty, **stop**: this lab needs an already deployed instance.

Collect the instance details and baseline HTTP response:

```bash
# Capture the managed EC2 instance ID from Terraform output.
INSTANCE_ID="$(terraform -chdir=terraform-vpc output -raw instance_id)"
# Capture the public IPv4 address from Terraform output.
PUBLIC_IP="$(terraform -chdir=terraform-vpc output -raw instance_public_ip)"
# Request the public web endpoint and display HTTP headers and response; expect status 200.
curl --connect-timeout 10 --max-time 20 -i "http://$PUBLIC_IP/"
```

Expect `HTTP/1.1 200 OK` (or an equivalent HTTP 200 response).

## 1. Make a controlled tag change

In `terraform-vpc/ec2.tf`, add this tag under the `tags` map of `aws_instance.main`:

```hcl
Updated = "2026-01-01"
```

Then:

```bash
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Ensure the plan proposes **only an in-place tag update**, not instance replacement. After review:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

Check the tag in AWS Console → EC2 → Instances or with `aws ec2 describe-instances`. A clean plan verifies the declared and observed states agree.

## 2. Break HTTP access but retain management access

Back up the working file **outside the repository**. Choose a new backup path if the named file already exists; do not overwrite an earlier known-good backup:

```bash
# Back up the known-good EC2 configuration before changing the ingress rule.
cp terraform-vpc/ec2.tf "$HOME/terraform-ec2-before-http-drill.tf"
```

Temporarily remove the entire `aws_vpc_security_group_ingress_rule.http` resource block from `terraform-vpc/ec2.tf`. Do **not** remove the security group, egress rule, EC2 instance or IAM role.

```bash
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

The intended plan removes **one HTTP ingress rule** and nothing else. If more resources would change, stop and investigate. Apply the reviewed change, then test:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Test external HTTP with short timeouts; failure is expected during the ingress drill.
curl --connect-timeout 5 --max-time 10 -i "http://$PUBLIC_IP/"
```

The connection should fail or time out. **Local terminal / CloudShell:** independently verify that Session Manager still works:

```bash
# Open an interactive remote shell on the selected EC2 instance using Session Manager.
aws ssm start-session --target "$INSTANCE_ID" --region eu-west-2
```

**Inside the EC2 instance (SSM session):** confirm the management and local application paths are healthy even though external HTTP failed.

```bash
# Display the remote machine name to confirm this is the EC2 shell.
hostname
# Check whether Nginx is running on the instance.
sudo systemctl is-active nginx
# Test HTTP directly on the instance; this bypasses the public ingress rule.
curl --connect-timeout 5 --max-time 10 -i http://localhost/
# Leave the SSM shell and return to the original terminal.
exit
```

Expect `active` and HTTP 200 from localhost; the external failure isolates the ingress path rather than Nginx. After exit, return to the original terminal. If Session Manager fails too, inspect the instance role, SSM agent, networking and your caller permissions before changing additional security rules.

## 3. Repair and verify

Restore the known-good configuration:

```bash
# Restore the known-good EC2 configuration, including the HTTP ingress rule.
cp "$HOME/terraform-ec2-before-http-drill.tf" terraform-vpc/ec2.tf
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

The plan should re-create **only the HTTP ingress rule**. Apply after checking:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Request the public web endpoint and display HTTP headers and response; expect status 200.
curl --connect-timeout 10 --max-time 20 -i "http://$PUBLIC_IP/"
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

**Success:** HTTP returns 200 and the final Terraform plan has no changes. The instance ID is unchanged. Keep the known-good backup until the recovery is verified. The exercise shows that you can fail one application path without automatically losing management access.

## 4. Optional drift check

Modify only the EC2 `Updated` tag directly in AWS to `2026-01-02` and compare `terraform plan -refresh-only` with a normal `terraform plan`. Restore `2026-01-01` through a reviewed Terraform apply. See [Chapter 11](../chapter-11-troubleshooting/README.md) for the same workflow using `Environment`.

## 5. Safe shutdown

From the **same** backend and workspace, preserve a private state copy outside Git. Choose a new backup filename if the example file already exists. If you imported the Chapter 11 bucket, retain the import resource file and its original variable value during cleanup:

```bash
# Restrict permissions on newly created files to your user.
umask 077
# Write a private state backup outside Git; state may include sensitive information.
terraform -chdir=terraform-vpc state pull > "$HOME/terraform-before-cleanup.tfstate"
# Ensure only your user can read or write the state backup.
chmod 600 "$HOME/terraform-before-cleanup.tfstate"
# Preview all resources Terraform would delete; stop if anything is outside the lab.
terraform -chdir=terraform-vpc plan -destroy
```

Confirm every proposed deletion belongs to this lab. Only then run:

```bash
# Delete resources managed by this state only after reviewing and confirming the destroy plan.
terraform -chdir=terraform-vpc destroy
# List resource addresses managed by the selected state; an empty list manages nothing.
terraform -chdir=terraform-vpc state list
```

An empty `state list` confirms no managed resources remain in this Terraform state. It does **not** delete the separately created, versioned S3 backend or any GitHub OIDC IAM role/provider. Inspect those separately, and do not destroy a shared identity provider or a backend still used elsewhere. Once the infrastructure is gone, `terraform apply` would recreate it, so do not run it unintentionally.
