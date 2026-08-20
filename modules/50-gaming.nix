# Steam/Proton, and the kernel-level changes that exist purely to support it.
{ config, pkgs, lib, constants, ... }:

{
  programs.steam = {
    enable = true;
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    protontricks.enable = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  programs.gamemode.enable = true;

  ##############################################################################
  # Bumped off the 25.11 default kernel (6.12) purely for NTSYNC support
  # (needs 6.14+) — the kernel-level Windows thread-sync mechanism Proton 11
  # uses, which helps most exactly where this box struggles: frametime
  # consistency in CPU-bound horde fights (Vermintide, Helldivers). Confirmed
  # available directly on this channel (25.11) — see constants.nix, no
  # unstable pull needed. Load the module explicitly; nothing wires it up
  # otherwise.
  ##############################################################################
  boot.kernelPackages = pkgs.${constants.kernelPackagesAttr};
  boot.kernelModules = [ "ntsync" ];

  # Several Proton titles exhaust the default mmap count and crash on launch.
  boot.kernel.sysctl."vm.max_map_count" = constants.protonMaxMapCount;
}
