# Everything that reads a physical (or virtual) input device: the gaming
# mouse, the keyboard/button remapper, and the uinput capability both of
# those — plus Sunshine, over in 60-sunshine-remote-play.nix — need to
# create virtual input devices at all.
{ config, pkgs, lib, constants, ... }:

let
  # nixpkgs 25.11 pins input-remapper 2.1.1, which has a real, currently-
  # open upstream regression: the GUI's live key-capture (reader-service)
  # builds its IPC pipe path as /tmp/input-remapper-{home}/..., using the
  # FULL home directory path where earlier versions used a bare username.
  # A path with slashes in it, interpolated where the rest of the code
  # expects one path segment, breaks the handshake between the GUI and its
  # reader-service — the GUI errors with "No such device or address"
  # trying to open a pipe that was never created. Already-configured
  # remaps (the persistent system service) were never affected by this
  # specific bug.
  #
  # Confirmed as a real regression, not guessed: read both 2.1.1 and 2.0.1's
  # source directly. 2.1.1's reader_service.py builds the path from
  # UserUtils.home (a full path). 2.0.1's builds it from a bare {USER}
  # string. Someone else hit the identical broken path on GitHub (issue
  # #1282, filed within the last several months), same failure signature.
  # A PR fixing this upstream is filed against sezanzeb/input-remapper.
  #
  # NOT a full downgrade to 2.0.1 — tried that first, and it broke presets
  # ("device is not grabbed" in the GUI): input-remapper tracks a config/
  # preset schema version with migrations that only run forward. Presets
  # saved under a newer version aren't necessarily understood by an older
  # one going backward, and 2.0.1 silently failing to parse a preset means
  # it never asks to grab the device that preset would apply to. Patching
  # the two broken lines directly onto 2.1.1 instead keeps the exact same
  # codebase — and therefore the exact same preset format already in use —
  # for everything except the one thing that's actually broken.
  #
  # The exact string below was confirmed present, verbatim, in 2.1.1's real
  # source before writing this substitution — not assumed to still match.
  inputRemapperFixed = pkgs.input-remapper.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace inputremapper/gui/reader_service.py \
        --replace-fail \
          'f"/tmp/input-remapper-{UserUtils.home}/reader-results"' \
          'f"/tmp/input-remapper-{UserUtils.user}/reader-results"' \
        --replace-fail \
          'f"/tmp/input-remapper-{UserUtils.home}/reader-commands"' \
          'f"/tmp/input-remapper-{UserUtils.user}/reader-commands"'
    '';
  });
in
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
    package = inputRemapperFixed;
  };

  # Creates the uinput group and loads the kernel module. Two independent
  # consumers now: Sunshine's virtual mouse/keyboard/gamepad (Moonlight input
  # injection) and input-remapper's evdev-level remapping. Neither works
  # without this. Redundant on 26.05+, still required on 25.11.
  hardware.uinput.enable = true;
}
