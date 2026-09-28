#!/usr/bin/env bash
# One-time setup for this project's zero-command auto-loading. Run once,
# from anywhere:
#   ./init-devenv.sh
# After that, plain `cd` into this project root (from anywhere) loads
# devenv/shell.nix by itself, and nix-direnv reloads it automatically
# whenever devenv/shell.nix or constants.nix changes. Nothing to type ever
# again after this.
#
# All this actually does is `direnv allow` on this project root — direnv
# refuses to run any .envrc it hasn't been explicitly told to trust, on
# purpose. Safe to re-run any time; it's a no-op if already allowed.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v direnv >/dev/null 2>&1; then
  echo "direnv isn't on PATH yet." >&2
  echo "Rebuild with modules/75-direnv.nix included (./rebuild.sh), then log" >&2
  echo "out and back in — the shell hook only reaches a FRESH login shell," >&2
  echo "not one already open — and run this script again." >&2
  exit 1
fi

direnv allow "$SCRIPT_DIR"

echo
echo "Done. From now on, plain \`cd $SCRIPT_DIR\` (or \`cd\` into it from"
echo "anywhere else, e.g. \`cd ~/projects/gamerig\`) loads the dev shell on"
echo "its own, and reloads itself whenever devenv/shell.nix or"
echo "constants.nix changes. No nix-shell, ever again."