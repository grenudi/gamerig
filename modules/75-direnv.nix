# direnv + nix-direnv. What actually makes ../devenv "0 commands" work: once
# this is active, `cd devenv` alone loads its shell.nix, and nix-direnv
# reloads it automatically whenever shell.nix or constants.nix changes — no
# manual `nix-shell` ever again. See devenv/init.sh for the one-time,
# per-folder step this still needs (direnv requires an explicit `direnv
# allow` before it will run anything it finds, on purpose — auto-executing
# whatever a directory's .envrc says on every cd would otherwise be a real
# way to get owned).
{ config, pkgs, lib, constants, ... }:

{
  programs.direnv = {
    enable = true;
    # nix-direnv (the faster, caching use_nix/use_flake) and bash/zsh/fish
    # shell integration are both already on by default the moment direnv
    # itself is enabled — nothing else to flip here.
  };

  # Doesn't reach an already-open terminal: the hook is sourced once, at
  # shell start. Log out and back in (or just open a fresh terminal) after
  # the first rebuild that includes this module, same as the note on the
  # module's own enable option.
}
