# Sunshine's shared configuration — the package build and the audio fix that
# don't change between profiles. NOT enabled here: this box's local session
# is Wayland by default now, and Sunshine's Wayland/KWin capture path isn't
# in the Sunshine version nixpkgs 25.11 currently pins (see constants.nix,
# streamingProfileName, for the version numbers). Actually turning Sunshine
# on, together with the X11 session it needs today, happens only in
# 82-streaming-specialisation.nix — reboot into that profile to stream.
{ config, pkgs, lib, constants, ... }:

{
  services.sunshine = {
    # NVENC needs CUDA. Without cudaSupport, h264_nvenc IS compiled in but
    # dies at runtime with "Cannot load libcuda.so.1" and Sunshine silently
    # falls back to software x264. Two things are missing without it:
    # SUNSHINE_ENABLE_CUDA, and the postFixup that puts /run/opengl-driver/lib
    # on the binary's runpath. cudaPackages pinned on purpose — see
    # constants.nix (CUDA 13 dropped offline compilation for sm_61, and the
    # GTX 1080 is sm_61).
    package = pkgs.sunshine.override {
      cudaSupport = true;
      cudaPackages = pkgs.${constants.cudaPackagesAttr};
    };

    settings = {
      # THE AUDIO FIX. On every stream connection Sunshine does:
      #   1. create its null sinks
      #   2. "Setting default sink to: [sink-sunshine-stereo]"
      #   3. "Found default monitor by name: <queries the default sink>"
      #   4. pa_simple_new() on whatever step 3 returned
      # Steps 2 and 3 race. Observed: correct once, then the STALE previous
      # default (silence), then EMPTY -> "pa_simple_new() failed: Invalid
      # argument" (silence). Naming the device explicitly means step 3 never
      # runs and there is nothing left to race. This exact string is one
      # Sunshine itself resolved and successfully opened, so it is
      # known-good — see constants.nix if a future Sunshine version changes
      # its default sink naming.
      audio_sink = constants.sunshineAudioSinkMonitor;
    };
  };
}
