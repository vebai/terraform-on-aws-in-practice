# Chapter 5 — Run an EC2 web server and access it safely

**Outcome:** Start Amazon Linux 2023 with Nginx, verify HTTP access and use AWS Systems Manager Session Manager without opening SSH port 22.

**Where to run:** Local terminal or AWS CloudShell, from the repository root, unless a block is explicitly labelled **Inside the EC2 instance (SSM session)**. Return to the local terminal before running Terraform or AWS CLI again.

## Starting state

Use the **same `terraform-vpc/` directory and state** as Chapter 4. The required EC2 configuration may already be present in `terraform-vpc/ec2.tf`, `instance_variables.tf` and `instance_outputs.tf`. If those files are absent, `add-to-terraform-vpc/` contains the three files to add to that root. **Do not copy them over newer files or declare the same resource twice.**

Verify the account and Region:

```bash
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
# Check syntax and configuration consistency; this does not deploy AWS resources.
terraform -chdir=terraform-vpc validate
# Read current state and AWS, then preview proposed changes; review before any apply.
terraform -chdir=terraform-vpc plan
```

The configuration uses a `t3.micro` instance, an IAM instance profile with `AmazonSSMManagedInstanceCore`, IMDSv2 and a security group allowing HTTP on port 80. Check regional instance quotas and available capacity. Public HTTP access is intended only for the test. The AMI lookup selects the most recent match; in a retained lab, a newly published AMI can trigger an instance replacement in the plan. Stop if a replacement is not part of the exercise.

## Create or verify the instance

Review the full Terraform plan, then apply *only if it matches your intended lab*:

```bash
# Apply only the intended changes after reviewing the plan and confirming the prompt.
terraform -chdir=terraform-vpc apply
# Read the EC2 instance identifier from the applied state.
terraform -chdir=terraform-vpc output instance_id
# Read the public IP address used for the external HTTP check from the applied state.
terraform -chdir=terraform-vpc output instance_public_ip
```

Check Nginx from your MacBook or CloudShell:

```bash
# Capture the public IPv4 address from Terraform output.
PUBLIC_IP="$(terraform -chdir=terraform-vpc output -raw instance_public_ip)"
# Request the public web endpoint and display HTTP headers and response; expect status 200.
curl --connect-timeout 10 --max-time 20 -i "http://$PUBLIC_IP/"
```

**Evidence:** An HTTP `200 OK` response and the Nginx page. User data may take a short time after instance launch; if it fails, inspect EC2 status checks and the user-data log via Session Manager.

## Open a Session Manager session

**Local terminal / CloudShell:** obtain the instance ID from Terraform, then start the remote connection. The CLI requires the Session Manager plugin ([installation guide](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)).

```bash
# Capture the managed EC2 instance ID from Terraform output.
INSTANCE_ID="$(terraform -chdir=terraform-vpc output -raw instance_id)"
# Open an interactive remote shell on the selected EC2 instance using Session Manager.
aws ssm start-session --target "$INSTANCE_ID" --region eu-west-2
```

This requires a functioning SSM agent, instance-role permissions, network connectivity to SSM endpoints and your own `ssm:StartSession` permission. From the AWS Console you can also select **EC2 → Instances → instance → Connect → Session Manager**.

**Inside the EC2 instance (SSM session):** once the prompt changes, run these non-destructive checks on the instance (not on your laptop):

```bash
# Display the remote machine name to confirm this is the EC2 shell.
hostname
# Show the OS user in the remote session.
whoami
# Check whether Nginx is running on the instance.
sudo systemctl is-active nginx
# Test HTTP directly on the instance; this bypasses the public ingress rule.
curl --connect-timeout 5 --max-time 10 -i http://localhost/
# Inspect recent user-data boot output for package and service startup evidence.
sudo tail -n 40 /var/log/cloud-init-output.log
# Leave the SSM shell and return to the original terminal.
exit
```

**Expected evidence:** The prompt is on the managed EC2 instance, Nginx reports `active`, and the local HTTP request returns 200. The launch log should include the user-data completion message (or provide evidence of a package/service failure). After `exit`, you are back in the original terminal. If the AWS console is used, terminate the session explicitly when finished.

**Verify:** Both public HTTP and the independent SSM connection work without opening inbound SSH. If local HTTP works but public HTTP fails, investigate the external network path before changing Nginx.

## If HTTP or Session Manager fails

For HTTP, check instance health, public IP, route table, port 80 security-group rule and Nginx status. For Session Manager, check instance profile, the attached managed policy, agent connectivity, endpoint access and the caller's IAM permissions. Session Manager and HTTP have **different network and authorisation paths**.

Retain the instance if continuing to [Chapter 6](../chapter-06-remote-state/README.md). Otherwise, review the destroy plan for **all** resources in the cumulative root before using `destroy`.
