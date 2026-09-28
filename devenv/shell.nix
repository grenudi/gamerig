# Isolated dev environment for editing this NixOS config — Nix + shell/bash.
# Lives in its own folder on purpose, separate from configuration.nix and
# the modules that actually build the system: nothing here is imported by
# configuration.nix, so it can't affect the system closure or need a
# rebuild to change. The Codium it provides is its own wrapped derivation
# with a fixed extension set too — separate from any plain `vscodium` you
# already run day to day, so it can't drift out of sync with, or depend on,
# whatever you've clicked "Install" on there.
#
# Manual entry (works with zero other setup), from the project root:
#   nix-shell devenv/shell.nix
# Leave it with `exit` or Ctrl-D, like any other shell.
#
# Zero-command entry: once ../modules/75-direnv.nix has been rebuilt and
# applied, and ../init-devenv.sh has been run once (see that file — it's
# the one-time `direnv allow` the project root needs), plain `cd` into the
# project root loads this automatically — no `cd devenv`, the root .envrc
# points here directly — and nix-direnv reloads it by itself whenever this
# file or ../constants.nix changes. No `nix-shell` typed ever again.
#
# Confirmed before writing this: `nix-shell`, `shell.nix`, `pkgs.mkShell`,
# and `vscode-with-extensions` are all classic, stable Nix mechanisms that
# predate flakes by years. None of this needs
# `experimental-features = nix-command flakes` — that setting isn't touched
# anywhere in this file or required to run it.
{ pkgs ? import <nixpkgs> { } }:

let
  constants = import ../constants.nix;

  # Every extension below was checked against nixpkgs' own curated
  # vscode-extensions set (pkgs/applications/editors/vscode/extensions) on
  # this branch before being listed here, rather than assumed — see the
  # note at the bottom of this file about the one thing that ISN'T in that
  # set.
  codiumWithExtensions = pkgs.vscode-with-extensions.override {
    vscode = pkgs.vscodium;
    vscodeExtensions = with pkgs.vscode-extensions; [
      # Nix formatting — two pre-packaged options exist; both are listed so
      # you can try each, but having both active means VSCode will ask which
      # one should own "Format Document" for .nix files until you set
      # "[nix]": { "editor.defaultFormatter": "..." } in settings, or just
      # delete the line for whichever one you don't want.
      kamadorueda.alejandra # opinionated, no config, most widely used now
      b4dm4n.vscode-nixpkgs-fmt # the older nixpkgs-fmt, if you prefer it

      # Shell (bash/sh) linting and formatting.
      timonwong.shellcheck
      mkhl.shfmt
    ];
  };
in

pkgs.mkShell {
  name = "${constants.hostName}-nix-devshell";

  packages = [
    codiumWithExtensions

    # CLI versions of the same tooling, so linting/formatting also works
    # from a plain terminal or a pre-commit hook, not only inside the editor.
    pkgs.nil # Nix language server (Rust) — fast, minimal
    pkgs.nixd # Nix language server (evaluation-aware — resolves pkgs.* completions via libnix)
    pkgs.alejandra
    pkgs.shellcheck
    pkgs.shfmt
  ];

  shellHook = ''
    echo "── ${constants.hostName} dev shell ── isolated from the system closure."
    echo "codium here is wrapped with: alejandra, nixpkgs-fmt, shellcheck, shfmt."
    echo "nil and nixd (Nix language servers) are on PATH as plain CLI tools too."
    echo
    echo "NOT bundled: a Nix syntax/IDE extension (go-to-def, hover, real"
    echo "completions). nixpkgs' curated extension set has Nix formatters but"
    echo "no hash-pinned Nix-IDE extension right now, and this file can't fetch"
    echo "one from the marketplace to compute a real hash for you — a fake one"
    echo "would just fail the build. Add jnoortheen.nix-ide yourself from"
    echo "Codium's Extensions panel (VSCodium points at Open VSX by default,"
    echo "should be there); it can use nil or nixd, both already on PATH."
  '';
}
