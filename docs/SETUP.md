# Install Terraform and configure AWS access

Use this guide before your first lab. The commands below run in a **local macOS or Linux terminal**. If you use AWS CloudShell, AWS CLI credentials are provided by the CloudShell session; check which tools are already available before installing anything.

## 1. Install Terraform 1.10 or later

Choose **one** installation method for your operating system. The labs use Terraform 1.10+ and the AWS provider 6.x. Keep Terraform below 2.0 unless the configuration has been checked with that major version.

### macOS (Homebrew)

```bash
# Add the official HashiCorp Homebrew tap.
brew tap hashicorp/tap
# Install Terraform from the HashiCorp tap.
brew install hashicorp/tap/terraform
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
```

If Terraform is already installed, check `terraform version` first. Do not install a second competing Terraform binary without checking your `PATH`.

### Ubuntu or Debian (APT)

```bash
# Refresh APT package indexes.
sudo apt-get update
# Install tools for downloading, verifying and extracting packages.
sudo apt-get install -y curl gpg unzip
# Download the HashiCorp signing key and install it in the designated APT keyring.
curl -fsSL https://apt.releases.hashicorp.com/gpg | \
  sudo gpg --batch --yes --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
# Register the HashiCorp APT repository for this system release and architecture.
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo "$VERSION_CODENAME") main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list >/dev/null
# Refresh APT package indexes.
sudo apt-get update
# Install Terraform from the configured package repository.
sudo apt-get install -y terraform
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
```

If the HashiCorp APT repository does not support your distribution release, use the installation instructions linked below rather than changing your release identifier to an unrelated version.

### Fedora (DNF)

```bash
# Install download and archive tools.
sudo dnf install -y curl unzip
# Add the official HashiCorp RPM repository.
curl -fsSL https://rpm.releases.hashicorp.com/fedora/hashicorp.repo |   sudo tee /etc/yum.repos.d/hashicorp.repo >/dev/null
# Install Terraform from the configured RPM repository.
sudo dnf install -y terraform
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
```

Use a Fedora release supported by HashiCorp's RPM repository. Check the official installation page if your release is not supported.

### Optional: manage Terraform versions with tfenv

If you work on multiple Terraform projects, [tfenv](https://github.com/tfutils/tfenv) lets you install and select different Terraform CLI versions. Use it **instead of** a standalone Terraform installation if you prefer version management. On macOS, install it with Homebrew; on Linux, follow the [tfenv installation instructions](https://github.com/tfutils/tfenv#installation). If Homebrew reports a conflict with an existing Terraform installation, resolve the conflict before continuing; check which executable your shell uses.

**Where to run:** Local terminal, from the cloned repository root.

```bash
# macOS only: install the Terraform version manager.
brew install tfenv
# Read this repository's pinned CLI version (the version used by CI).
cat .terraform-version
# Install the version specified in .terraform-version (1.16.3).
tfenv install
# List the Terraform versions available locally.
tfenv list
# Confirm your shell resolves Terraform through the version manager.
command -v terraform
# Confirm the pinned version is active before running the labs.
terraform version
```

To inspect a different CLI version, install it and override the repository pin for a single command. For example:

```bash
# Install another CLI version supported by the configuration's declared version range.
tfenv install 1.10.5
# Temporarily select that version for this command only; no AWS resources change.
TFENV_TERRAFORM_VERSION=1.10.5 terraform version
# Confirm the repository's pinned version is active again.
terraform version
```

The `.terraform-version` file selects the repository's tested CLI version. An exported `TFENV_TERRAFORM_VERSION` takes precedence; clear an unintended override before continuing. Other CLI versions within the declared range are not automatically validated by this repository. Test them in a fresh checkout with `init -backend=false`, `fmt -check` and `validate` before considering use. Keep the tested version for an existing deployment; do not downgrade a live state file or change the provider lock file merely to switch CLI versions. Terraform CLI and AWS provider versions are managed separately.

## 2. Install AWS CLI v2

### macOS (Homebrew)

```bash
# Install the AWS CLI with Homebrew.
brew install awscli
# Confirm AWS CLI v2 is installed.
aws --version
```

### Linux (x86_64 or ARM64)

```bash
# Select the AWS CLI installer matching the CPU architecture; stop if unsupported.
case "$(uname -m)" in
  x86_64) aws_arch=x86_64 ;;
  aarch64) aws_arch=aarch64 ;;
  *) echo "Unsupported CPU architecture" >&2; exit 1 ;;
esac
# Create an isolated temporary directory for the installer.
aws_tmp="$(mktemp -d)"
# Download the official AWS CLI v2 archive for this architecture.
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${aws_arch}.zip" -o "$aws_tmp/awscliv2.zip"
# Extract the downloaded installer in the temporary directory.
unzip -q "$aws_tmp/awscliv2.zip" -d "$aws_tmp"
# Run the official AWS CLI installer or update an existing installation.
sudo "$aws_tmp/aws/install" --update
# Remove only the temporary installer directory just created above.
rm -rf "$aws_tmp"
# Confirm AWS CLI v2 is installed.
aws --version
```

AWS CLI v2 should be shown in the output of `aws --version`. If an older binary appears, inspect your shell `PATH` before proceeding.

## 3. Configure an AWS identity

You need an AWS account and permission to create and remove resources required by the lab. **Never place access keys, credentials or Terraform state in the repository.** For local authentication, prefer IAM Identity Center or an existing managed AWS CLI profile over long-lived IAM user keys.

### Option A: IAM Identity Center (SSO)

Use this option when your organisation has granted you an IAM Identity Center assignment. Have the SSO start URL (or issuer URL) and SSO Region available.

```bash
# Configure an IAM Identity Center profile interactively.
aws configure sso --profile terraform-lab
# Obtain temporary credentials for the authorised profile.
aws sso login --profile terraform-lab
# Record the lab Region in this AWS CLI profile.
aws configure set region eu-west-2 --profile terraform-lab
# Select the intended AWS CLI profile for this shell.
export AWS_PROFILE=terraform-lab
# Set the AWS CLI Region for this shell to match the lab.
export AWS_REGION=eu-west-2
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
```

The SSO setup is interactive. Select the authorised account and permission set; do not assume a role you have not been granted.

### Option B: Use an existing configured profile

```bash
# List available AWS CLI profile names.
aws configure list-profiles
# Select the intended AWS CLI profile for this shell.
export AWS_PROFILE=your-existing-profile
# Set the AWS CLI Region for this shell to match the lab.
export AWS_REGION=eu-west-2
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
```

Replace `your-existing-profile` with a profile you already configured. If your environment supplies temporary credentials through a managed role, keep its prescribed authentication method rather than creating new credentials.

## 4. Verify before running Terraform

Run these commands from the repository root:

```bash
# Show the installed Terraform version; check it meets the lab requirement.
terraform version
# Confirm AWS CLI v2 is installed.
aws --version
# Show active AWS CLI configuration and credential source (masked values).
aws configure list
# Show the actual AWS caller and account; stop if they are not your lab identity.
aws sts get-caller-identity
```

Check that Terraform is version 1.10 or newer, AWS CLI reports version 2, and the AWS account is the one you intend to use. The examples use **London (`eu-west-2`)**, regardless of where you live; US readers can use this Region too without changing the instructions. Check the Region independently if using a different account or profile. AWS resources may incur charges.

Remember that the AWS CLI profile Region, Terraform provider Region and backend Region are distinct settings. If choosing a different Region, update all explicit Region references and bucket location constraints appropriately; for example, S3 bucket creation in us-east-1 omits LocationConstraint.

Now open [Chapter 1](../chapters/chapter-01-understand-terraform/README.md) and follow its steps. Later EC2 labs can also require the [AWS Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for CLI sessions.

Official references: [Install Terraform](https://developer.hashicorp.com/terraform/install), [Install AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), [Configure AWS IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html).
