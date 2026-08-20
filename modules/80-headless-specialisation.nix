# OPTIONAL SECOND BOOT ENTRY — "NixOS - headless"
#
# Only needed if the monitor comes off again. Restores the fake-display
# setup: forces DFP-0 (DVI-D-0) connected so X has something to draw on with
# nothing physically attached, at a fixed resolution.
#
# This is NOT the default. Everything else in ./modules is the
# normal-monitor system; that's what plain "NixOS" boots.
{ config, pkgs, lib, constants, ... }:

{
  specialisation.${constants.headlessProfileName}.configuration = {
    system.nixos.tags = [ constants.headlessProfileName ];

    services.xserver.deviceSection = ''
      Option "AllowEmptyInitialConfiguration"
      Option "ConnectedMonitor" "DFP-0"
      Option "ModeValidation" "AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck, NoHorizSyncCheck, NoVertRefreshCheck, NoDFPNativeResolutionCheck, NoDualLinkDVICheck, NoDisplayPortBandwidthCheck, NoVirtualSizeCheck, NoTotalSizeCheck"
      Option "DPI" "96 x 96"
    '';

    # The modelines use minimal blanking with pixel clocks solved exactly for
    # the labeled refresh rate rather than rounded to a 0.25MHz step, so
    # 60.00Hz really is 60.000000000Hz — rounding is what made it come out
    # as 59.99. Left as literal, verified-correct strings rather than
    # regenerated from a formula — see the note in constants.nix for why.
    services.xserver.monitorSection = ''
      HorizSync 28.0 - 400.0
      VertRefresh 48.0 - 165.0
      Modeline "1920x1080_144" 327.674880  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
      Modeline "1920x1080_120" 273.062400  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
      Modeline "1920x1080_60"  136.531200  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
    '';

    services.xserver.resolutions = [ constants.headlessResolution ];
    services.xserver.virtualScreen = constants.headlessResolution;

    # A faked display never sleeps gracefully — once DPMS blanks it the
    # driver drops the CRTC and won't restore it without a reboot.
    environment.etc."xdg/powermanagementprofilesrc".text = ''
      [AC][DPMSControl]
      idleTime=0
      lockBeforeTurnOff=0

      [AC][DimDisplay]
      idleTime=0

      [AC][SuspendSession]
      idleTime=0
      suspendType=0
    '';
  };
}
