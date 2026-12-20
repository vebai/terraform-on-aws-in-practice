# Install GitHub CLI

GitHub CLI (`gh`) lets you manage GitHub repositories, pull requests
and GitHub Actions from your terminal. Run the installation steps in your local OS terminal. Run the final verification from the cloned repository root.

## macOS (Homebrew)

```bash
# Install GitHub CLI with Homebrew.
brew install gh
# Check the installed GitHub CLI version.
gh --version
# Authenticate GitHub CLI interactively to your intended GitHub account.
gh auth login
# Verify the current GitHub CLI login.
gh auth status
```

To upgrade an existing installation:

```bash
# Update an existing GitHub CLI installation.
brew upgrade gh
```

## Ubuntu

```bash
# Refresh available package metadata.
sudo apt update
# Install the GitHub CLI package.
sudo apt install gh
# Check the installed GitHub CLI version.
gh --version
# Authenticate GitHub CLI interactively to your intended GitHub account.
gh auth login
```

If the Ubuntu repository does not provide GitHub CLI, follow
the official installation instructions:

https://github.com/cli/cli/blob/trunk/docs/install_linux.md

## Windows

Use the official installation instructions:

https://cli.github.com/

## Verify

```bash
# Verify the current GitHub CLI login.
gh auth status
# Show the GitHub repository associated with this working copy.
gh repo view
```

These commands confirm that GitHub CLI is authenticated
and can access the current repository. Confirm the signed-in GitHub user and repository are the intended ones before pushing changes or dispatching workflows.
