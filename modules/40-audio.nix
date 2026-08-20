# PipeWire, replacing PulseAudio outright.
{ config, pkgs, lib, constants, ... }:

{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  ##############################################################################
  # Deliberately NOT disabling the real ALSA cards (GP104 HDMI codec,
  # Starship/Matisse chipset).
  #
  # Tried that (device.disabled = true on both). It worked, but made things
  # worse: it removed the only fallback default sink, so Sunshine's racing
  # query returned empty instead of merely wrong. The audio_sink setting in
  # 60-sunshine-remote-play.nix is the actual fix. Both cards stay enabled
  # and toggleable in KDE's settings.
  ##############################################################################
}
