# The account this box runs as, and everything installed for the human (or
# the games) using it.
{ config, pkgs, lib, constants, ... }:

{
  users.users.${constants.username} = {
    isNormalUser = true;
    description = constants.username;
    # "uinput" lets Sunshine create the virtual mouse/keyboard/gamepad that
    # Moonlight's input events are injected through (input-remapper needs it
    # too — see 30-input-devices.nix).
    extraGroups = [ "networkmanager" "wheel" "uinput" ];
    packages = with pkgs; [ kdePackages.kate ];
  };

  programs.firefox.enable = true;
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    git
    gh

    keepassxc
    kdePackages.kdeconnect-kde

    telegram-desktop
    qtox
    discord

    piper
    vscodium
    btop
    htop
    furmark
    mangohud
    protonup-qt
    tmux
    pciutils
    lm_sensors
    nvtopPackages.nvidia
    xorg.xrandr
    kdePackages.kconfig # kwriteconfig6 / kreadconfig6
    pulseaudio # pactl, for debugging the audio graph
  ];

  programs.kdeconnect.enable = true;
}
