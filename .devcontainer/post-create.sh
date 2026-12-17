#!/usr/bin/env bash
# Runs once, the first time the container is built.
set -euo pipefail

# Named volumes start out owned by root; hand them to the vscode user.
sudo chown vscode:vscode "$HOME/.config"
sudo chown -R vscode:vscode "$HOME/.aws" "$HOME/.config/gh"

# Python tools live in a venv inside the container, not in your Mac's repo folder.
python -m venv "$HOME/.venv"
"$HOME/.venv/bin/pip" install --quiet --upgrade pip
"$HOME/.venv/bin/pip" install --quiet -r requirements-dev.txt

# Activate the venv in every new terminal (single quotes are intended:
# $HOME should expand when .bashrc runs, not now).
# shellcheck disable=SC2016
if ! grep -qF 'source "$HOME/.venv/bin/activate"' "$HOME/.bashrc"; then
echo 'source "$HOME/.venv/bin/activate"' >> "$HOME/.bashrc"
fi

# Shortcut: tf = terraform, plus Tab completeion.
if ! grep -qF 'alias tf=terraform' "$HOME/.bashrc"; then
    echo 'alias tf=terraform' >> "$HOME/.bashrc"
fi

terraform -install-autocomplete 2>/dev/null || true

# Install the git hooks only once the pre-commit config exists.
if [ -f .pre-commit-config.yaml ]; then
"$HOME/.venv/bin/pre-commit" install
fi
echo "--- Tool versions ---"
terraform version | head -n 1
tflint --version | head -n 1
aws --version
gh --version | head -n 1
"$HOME/.venv/bin/python" --version
"$HOME/.venv/bin/pre-commit" --version
"$HOME/.venv/bin/checkov" --version
