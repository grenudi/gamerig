# Everything that reads a physical (or virtual) input device: the gaming
# mouse, the keyboard/button remapper, and the uinput capability both of
# those — plus Sunshine, over in 60-sunshine-remote-play.nix — need to
# create virtual input devices at all.
{ config, pkgs, lib, constants, ... }:

{
  # ratbagd — daemon that programs gaming mice (Logitech G305 button/DPI/
  # report-rate config via Piper). Also puts `ratbagctl` on PATH.
  services.ratbagd.enable = true;

  # Logitech wireless: udev rules, plus Solaar for battery level and
  # re-pairing the Lightspeed receiver. Not needed for button programming.
  hardware.logitech.wireless = {
    enable = true;
    enableGraphical = true; # adds Solaar
  };

  services.input-remapper = {
    enable = true;
    enableUdevRules = true; # off by default in NixOS — hotplugged wireless
                             # receivers won't be picked up without this
  };

  # Creates the uinput group and loads the kernel module. Two independent
  # consumers now: Sunshine's virtual mouse/keyboard/gamepad (Moonlight input
  # injection) and input-remapper's evdev-level remapping. Neither works
  # without this. Redundant on 26.05+, still required on 25.11.
  hardware.uinput.enable = true;
}
