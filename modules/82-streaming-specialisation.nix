# OPTIONAL BOOT ENTRY — "NixOS - streaming"
#
# The X11 session Sunshine actually needs, confined to its own profile
# rather than being the everyday default. Reboot into this specifically to
# stream; reboot back into plain "NixOS" for local Wayland work.
#
# Why this exists instead of just running Sunshine under Wayland: Sunshine's
# native Wayland/KWin capture is real (shipped in v2026.516.143833, May
# 2026) but nixpkgs 25.11 currently pins Sunshine 2025.924.154138 — eight
# months older, predating that capture path entirely. Confirmed by reading
# the actual pinned version in nixpkgs' source, not assumed. Until the
# channel catches up, X11 is the only capture method proven to work on this
# box, so it lives here instead of holding the default session hostage to
# it.
#
# Overriding services.displayManager.defaultSession needs lib.mkForce: the
# base config (20-desktop-session.nix) already sets it plainly, and a
# specialisation's configuration block is just another module layered on
# top of the same evaluation — two plain definitions of the same option
# would be a build-time conflict, not an automatic override. Nothing else
# below needs mkForce, since the base module never sets services.sunshine.
# enable/autoStart/openFirewall/settings.capture at all — those are unset
# (module defaults) rather than plainly assigned, so setting them here for
# the first time doesn't conflict with anything.
{ config, pkgs, lib, constants, ... }:

{
  specialisation.${constants.streamingProfileName}.configuration = {
    system.nixos.tags = [ constants.streamingProfileName ];

    services.displayManager.defaultSession = lib.mkForce "plasmax11";

    services.sunshine = {
      enable = true;
      autoStart = true;
      openFirewall = true;

      settings = {
        # Enabling cudaSupport (60-sunshine-remote-play.nix) also makes
        # NvFBC available, and Sunshine's autodetect prefers it — but on
        # this box NvFBC repeatedly logged "capture session must be
        # recreated" every 30-90s, each one a real capture stall. X11
        # capture never showed this.
        capture = "x11";
      };
    };
  };
}
