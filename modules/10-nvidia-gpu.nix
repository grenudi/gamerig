# GPU driver. GTX 1080 is Pascal — this whole file assumes that and will
# fail loudly (via the assertion) rather than silently if that ever changes.
{ config, pkgs, lib, constants, ... }:

let
  # On this channel (25.11, nixos-25.11) `nvidiaPackages.stable` IS 580.142 —
  # the last branch that supports Pascal. `legacy_580` does not exist as an
  # attribute here yet; it gets created only once stable moves past 580.
  nvidiaDriver = config.boot.kernelPackages.nvidiaPackages.stable;

  # --- Cosmetic only: silence upstream GTK3 deprecation spam ----------------
  # nvidia-settings (the GUI control panel, built from NVIDIA's own source)
  # still uses GTK2-era widgets — GtkTable, GtkVBox/HBox, gtk_misc_set_
  # alignment — that GTK3 has marked deprecated in favour of GtkGrid/GtkBox.
  # It's NVIDIA's own C source (ctkvdpau.c, ctkgridlicense.c, ctkpowermode.c),
  # not anything in this config, and the build already succeeds regardless —
  # these are -Wdeprecated-declarations warnings, not errors.
  #
  # Verified against nixpkgs' actual source before writing this: the
  # `settings` derivation (pkgs/os-specific/linux/nvidia-x11/settings.nix) is
  # a plain stdenv.mkDerivation with a standard Makefile build and no
  # existing CFLAGS override, and the NixOS module wires
  # `hardware.nvidia.nvidiaSettings` straight to `cfg.package.settings` — so
  # overriding `.settings` on the package here reaches exactly the one
  # derivation being built, and nothing else. NIX_CFLAGS_COMPILE is read by
  # the stdenv cc-wrapper for every gcc invocation the Makefile makes, so one
  # flag here reaches all of them. Not able to actually run the build in the
  # sandbox this was written in, though — worth a `nixos-rebuild dry-build`
  # first, same as any override.
  #
  # If you never actually open the nvidia-settings GUI (nvidia-smi, nvtop,
  # and btop all come from elsewhere and are unaffected either way), the more
  # thorough fix is to stop building it at all — set nvidiaSettings = false
  # below instead of using nvidiaDriverQuiet. That removes this entire
  # compile, and its warnings, rather than just quieting it.
  nvidiaDriverQuiet = nvidiaDriver // {
    settings = nvidiaDriver.settings.overrideAttrs (old: {
      NIX_CFLAGS_COMPILE = "${old.NIX_CFLAGS_COMPILE or ""} -Wno-deprecated-declarations";
    });
  };
in
{
  services.xserver.videoDrivers = [ "nvidia" ];

  ##############################################################################
  # NVIDIA — this block is not optional.
  #
  # The driver branch pinned in constants.nvidiaMaxSupportedBranch is the
  # LAST one supporting Maxwell/Pascal/Volta. Past it the driver logs "No
  # NVIDIA GPU found" and you get no display at all, with nothing obviously
  # wrong in the config. The assertion below turns a future channel bump past
  # that branch into a build-time error instead of a dark machine.
  #
  # NOTE: no deviceSection / monitorSection / ConnectedMonitor here on
  # purpose. Those were needed only when the GPU had nothing plugged in, and
  # ConnectedMonitor in particular REPLACES the driver's connection detection
  # outright — with it set, a physically attached monitor is never even
  # looked at. That is exactly what caused the black screen. Normal
  # autodetection reads the monitor's real EDID and Just Works.
  ##############################################################################
  hardware.nvidia = {
    package = nvidiaDriverQuiet;
    open = false; # Pascal has NO open-kernel-module support
    modesetting.enable = true;
    nvidiaSettings = true;
    nvidiaPersistenced = true;
  };

  assertions = [
    {
      assertion = builtins.compareVersions nvidiaDriver.version constants.nvidiaMaxSupportedBranch < 0;
      message = ''
        nvidiaPackages.stable is now ${nvidiaDriver.version}, past the ${constants.nvidiaMaxSupportedBranch} branch.
        The GTX 1080 (GP104, Pascal) is unsupported beyond ${constants.nvidiaMaxSupportedBranch}.xx. Pin the driver
        at 580 (nvidiaPackages.legacy_580 if it exists on this channel) before
        rebuilding this machine.
      '';
    }
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # required by Steam/Proton
  };
}
