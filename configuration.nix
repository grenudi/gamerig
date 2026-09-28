# Entry point only. Everything that actually configures the machine lives in
# ./modules, split by purpose and numbered in the order it makes sense to
# read them — hardware and boot first, then drivers, then the graphical
# session, then the things layered on top of it.
#
# Numbering is for humans, not Nix: the module system merges options by type
# (lists concatenate, attrsets merge, etc.) rather than "last file wins" for
# a plain value. Two modules setting the exact same option to different
# values is a build-time conflict, not a silent override — so the numbers
# tell you what order to *read* things in, and 90-batch.nix is where you
# reach for `lib.mkForce` (see that file) on the rare occasion something
# genuinely needs to win over an earlier module.
#
# UNSTABLE PACKAGES: not used anywhere right now — every package and NixOS
# module this config touches (linuxPackages_6_18/7.x, cudaPackages_12_8,
# ratbagd, input-remapper, hardware.logitech, rasdaemon, qt6.qtshadertools)
# was confirmed to already exist directly on this branch (nixos-25.11) by
# checking nixpkgs' own source, not assumed. If something genuinely needs a
# newer package later, the non-flake way to reach for just that one package
# without moving the whole system off stable is:
#
#   1. sudo nix-channel --add https://nixos.org/channels/nixos-unstable nixos-unstable
#      sudo nix-channel --update
#   2. In the module that needs it:
#        let pkgsUnstable = import <nixos-unstable> { inherit (pkgs) system config; };
#        in { environment.systemPackages = [ pkgsUnstable.thatOnePackage ]; }
#
# That pulls one package from unstable while everything else — including the
# rest of that same module — keeps building against stable. No flakes
# involved. Nothing below does this yet.
{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix

    ./modules/00-boot-and-system.nix
    ./modules/10-nvidia-gpu.nix
    ./modules/20-desktop-session.nix
    ./modules/21-cosmic-desktop.nix
    ./modules/30-input-devices.nix
    ./modules/40-audio.nix
    ./modules/50-gaming.nix
    ./modules/60-sunshine-remote-play.nix
    ./modules/70-packages-and-user.nix
    ./modules/75-direnv.nix
    ./modules/80-headless-specialisation.nix
    ./modules/82-streaming-specialisation.nix
    ./modules/85-cleanup.nix
    ./modules/90-batch-1-teamspeak-qtox.nix
    ./modules/95-veilid.nix
    ./modules/96-easyeffects.nix
  ];

  # Makes `constants` available as a module argument everywhere below —
  # `{ config, pkgs, lib, constants, ... }:` — without every module having to
  # `import ./constants.nix` itself. This is the classic (non-flake)
  # mechanism; flakes would use `specialArgs` for the same purpose instead.
  _module.args.constants = import ./constants.nix;

  # Special, one-time value — NOT a "current version" tracker, so it does NOT
  # move into constants.nix. NixOS uses it to know which defaults you
  # originally installed with; changing it after the fact can silently change
  # the behaviour of unrelated services. Leave it exactly as it is.
  system.stateVersion = "25.11"; # Did you read the comment?
}
