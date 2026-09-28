# The graphical session itself: X server, display manager, autologin,
# keyboard layout, and lock-screen behaviour while streaming.
{ config, pkgs, lib, constants, ... }:

{
  ##############################################################################
  # DESKTOP
  #
  # Wayland by default now. Two reasons: KDE has announced Plasma 6.8
  # (~early 2027) will drop X11 support entirely, so staying on X11
  # indefinitely isn't actually an option — and Sunshine no longer requires
  # it to be the default just to keep working, since streaming now lives in
  # its own specialisation (82-streaming-specialisation.nix) rather than
  # sharing this session.
  #
  # NOT a naive "plasma${protocol}" concatenation — Plasma 6's actual session
  # IDs aren't symmetric: the Wayland session is named plain "plasma", the
  # X11 one is "plasmax11" (confirmed against nixpkgs' own plasma6 module).
  # Concatenating would have silently produced "plasmawayland", which SDDM
  # wouldn't recognise.
  ##############################################################################
  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;
  services.displayManager.defaultSession =
    if constants.localSessionProtocol == "wayland" then "plasma" else "plasmax11";

  
  # Autologin so a graphical session exists without anyone physically at the
  # keyboard. Set enable = false if you'd rather have a login prompt and
  # only use this session while already logged in.
  # services.displayManager.autoLogin = {
  #   enable = true;
  #   user = constants.username;
  # };

  services.xserver.xkb = {
    layout = constants.keyboardLayout;
    variant = constants.keyboardVariant;
  };

  services.printing.enable = true;
  services.openssh.enable = true;

  ##############################################################################
  # Don't let the screen lock during a stream.
  #
  # Kept from the headless era but still wanted: if the session locks while
  # you're connected from Moonlight, you get a lock screen you can't easily
  # dismiss remotely. DPMS/blanking is deliberately NOT disabled here anymore
  # — with a real monitor you want it to sleep normally. If a remote
  # connection ever fails to wake the display, add DPMSControl idleTime=0
  # back to the powermanagementprofilesrc file in
  # 80-headless-specialisation.nix.
  #
  # ~/.config wins over /etc/xdg, so if a session already wrote these, run:
  #   kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false
  ##############################################################################
  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=${lib.boolToString constants.lockScreenDuringStream}
    LockOnResume=${lib.boolToString constants.lockScreenDuringStream}
  '';
}
