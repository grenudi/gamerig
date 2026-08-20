#!/usr/bin/env bash
# One-time setup for this folder's zero-command auto-loading. Run once:
#   ./init.sh
# After that, plain `cd devenv` (from anywhere) loads the dev shell by
# itself, and nix-direnv reloads it automatically whenever shell.nix or
# ../constants.nix changes. Nothing to type ever again after this.
#
# All this actually does is `direnv allow` on this folder. direnv refuses to
# run any .envrc it hasn't been explicitly told to trust, on purpose —
# auto-executing whatever a directory's .envrc says on every cd would
# otherwise be a real way to get owned by a malicious repo. Safe to re-run
# any time; it's a no-op if this folder is already allowed.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v direnv >/dev/null 2>&1; then
  echo "direnv isn't on PATH yet." >&2
  echo "Rebuild with ../modules/75-direnv.nix included (../rebuild.sh)," >&2
  echo "then log out and back in — the shell hook only reaches a FRESH" >&2
  echo "login shell, not one already open — and run this script again." >&2
  exit 1
fi

direnv allow "$SCRIPT_DIR"

echo
echo "Done. From now on, plain \`cd $SCRIPT_DIR\` (or \`cd devenv\` from its"
echo "parent) loads the dev shell on its own, and reloads itself whenever"
echo "shell.nix or ../constants.nix changes. No nix-shell, ever again."
