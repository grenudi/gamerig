# Single source of truth for values that appear more than once, or that
# would need to change together if the hardware or setup changes. If a value
# only ever appears in one place and has no real chance of being reused or
# drifting out of sync with a copy of itself, it stays inline in its module
# instead — wrapping every literal in this file regardless of duplication
# would just trade one kind of noise for another.
#
# Plain data only, on purpose: no `pkgs`, no `lib`, nothing to call. Modules
# get this via `_module.args.constants` (set once in configuration.nix), so
# they never need to `import` this file themselves — just add `constants` to
# their own `{ config, pkgs, lib, constants, ... }:` signature.
{
  ##############################################################################
  # SYSTEM IDENTITY
  ##############################################################################
  hostName = "gamerig";
  username = "_"; # referenced by users.users, autoLogin, and description
  timeZone = "Europe/Berlin";

  # UI language stays English; regional formatting (dates, numbers, currency,
  # paper size, etc.) follows German conventions. See 00-boot-and-system.nix
  # for how this expands into the full LC_* set.
  uiLocale = "en_US.UTF-8";
  regionLocale = "de_DE.UTF-8";

  keyboardLayout = "us";
  keyboardVariant = "";

  ##############################################################################
  # LOCAL SESSION
  ##############################################################################
  # Wayland by default now — see 20-desktop-session.nix for the reasoning
  # (mainly: KDE is dropping X11 entirely in Plasma 6.8, ~early 2027, and
  # Sunshine no longer needs X11 to be the default just to keep working, see
  # below). Used only for the LOCAL desktop session; Sunshine's capture
  # method is no longer derived from this — see streamingProfileName below.
  localSessionProtocol = "wayland";

  # Never lock the screen while a stream might be connected — a lock screen
  # you can't dismiss remotely is worse than no lock at all here.
  lockScreenDuringStream = false;

  ##############################################################################
  # NVIDIA / GTX 1080 (GP104, Pascal)
  ##############################################################################
  # Last driver branch with Pascal support. Anything past this silently drops
  # the card ("No NVIDIA GPU found", no display, nothing obviously wrong) —
  # the assertion in 10-nvidia-gpu.nix turns that into a build-time error
  # instead of a dark machine.
  nvidiaMaxSupportedBranch = "581";

  ##############################################################################
  # KERNEL / PROTON
  ##############################################################################
  # Bumped off the 25.11 default (6.12) purely for NTSYNC (needs 6.14+),
  # which Proton 11 uses for Windows-style thread sync — the thing that
  # actually helps horde-fight frametime consistency in Vermintide/Helldivers.
  # Anything 6.14+ works; 6.18 was picked as the boring, already-on-25.11
  # option over 7.x so the Pascal driver isn't the one taking the risk of an
  # unproven newer kernel.
  kernelPackagesAttr = "linuxPackages_6_18";

  # The documented fix for Proton titles exhausting the default mmap count
  # and crashing on launch. Not "our" number — this exact value is what
  # Steam/Proton guidance asks for; named here so it reads as "the Proton
  # value" rather than a mystery integer if it's ever touched.
  protonMaxMapCount = 2147483642;

  ##############################################################################
  # SUNSHINE
  ##############################################################################
  # CUDA 13 dropped offline compilation for sm_61 (the GTX 1080's compute
  # capability), so this stays below 13 on purpose — see
  # 60-sunshine-remote-play.nix for why cudaSupport is needed at all (NVENC).
  cudaPackagesAttr = "cudaPackages_12_8";

  # The null-sink monitor name Sunshine's own audio_sink setting resolved to
  # and successfully opened during testing — see 60-sunshine-remote-play.nix
  # for why naming it explicitly avoids a startup race. If a future Sunshine
  # version changes its default sink naming, this is the one line to update.
  sunshineAudioSinkMonitor = "sink-sunshine-stereo.monitor";

  ##############################################################################
  # HEADLESS SPECIALISATION (fallback profile if the monitor comes off)
  ##############################################################################
  headlessProfileName = "headless"; # names both the specialisation and its tag
  headlessResolution = {
    x = 1920;
    y = 1080;
  };

  ##############################################################################
  # STREAMING SPECIALISATION (X11 + Sunshine, opt-in via reboot)
  ##############################################################################
  # Sunshine's native Wayland/KWin capture is real (shipped in v2026.516.x,
  # May 2026) but nixpkgs 25.11 currently pins Sunshine 2025.924 — eight
  # months older, predating that capture path entirely. Until the channel
  # catches up (or this is deliberately overridden to build a newer Sunshine
  # from source), X11 is the only capture method that actually works on this
  # box. Rather than hold the whole local session hostage to that, it's
  # confined to its own specialisation — see 82-streaming-specialisation.nix.
  streamingProfileName = "streaming";

  # NOT centralised here on purpose: the Modeline pixel-clock numbers in
  # 80-headless-specialisation.nix. Those are solved exactly for each refresh
  # rate rather than rounded to a 0.25 MHz step (that rounding is what made
  # 60 Hz come out as 59.99 originally). Reconstructing them from a formula
  # here risks silently reintroducing that bug, for a fallback profile that's
  # rarely even active — they're left as verified-correct literals instead,
  # with a comment in that file pointing back here.

  ##############################################################################
  # MISC TUNABLES
  ##############################################################################
  # Used in two places that need to agree: 00-boot-and-system.nix caps how
  # many entries systemd-boot keeps on the (small) ESP boot partition, and
  # 85-cleanup.nix actually prunes /nix/var/nix/profiles/system down to the
  # same count. Those are two different mechanisms covering two different
  # kinds of disk (ESP vs. the Nix store) — see the comment at the top of
  # 85-cleanup.nix for why both are needed and neither implies the other.
  bootGenerationsToKeep = 7;
  zramMemoryPercent = 25; # box has 32 GB installed
}
