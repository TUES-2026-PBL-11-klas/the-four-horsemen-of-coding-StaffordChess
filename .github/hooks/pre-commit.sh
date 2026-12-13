#!/usr/bin/env bash
# Blocks commits that contain hard-coded secrets (API keys, passwords, tokens).
# Install:  git config core.hooksPath .github/hooks
#           (and make sure this file is executable: chmod +x .github/hooks/pre-commit.sh)

if ! command -v gitleaks &> /dev/null; then
    echo "pre-commit: gitleaks is not installed - see https://github.com/gitleaks/gitleaks#installing" >&2
    exit 1
fi

if ! gitleaks protect --staged --redact --verbose; then
    echo "-----------------------------------------------------------" >&2
    echo "pre-commit: gitleaks found possible secrets in staged files." >&2
    echo "Remove them (use env vars / Vault / External Secrets) and retry." >&2
    echo "-----------------------------------------------------------" >&2
    exit 1
fi
