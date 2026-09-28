# COSMIC (System76's Rust/Smithay desktop) as a second, selectable session
# alongside Plasma (20-desktop-session.nix) — both stay available at the
# SDDM login screen, exactly like plasma/plasmax11 already are. Picking
# "Cosmic" there is the only step needed after rebuilding; no display
# manager change required, since services.displayManager.sessionPackages is
# what registers a session, independent of which greeter is running.
#
# Entirely from nixpkgs-unstable now — both the module (the wiring: which
# packages count as essential, how systemd/PAM/portals get configured) AND
# every package it references, from the same pinned snapshot. Earlier
# drafts of this file tried a narrower approach — stable module, a few
# individually-bumped packages — specifically to avoid mixing a stable
# module's wiring against unstable package versions, after finding a real
# case where that breaks (`cosmic-applibrary` renamed to
# `cosmic-app-library` between channels, so a partial swap fails outright).
# Using unstable for both sides together resolves that mismatch properly
# instead of working around it, which is why this no longer needs to
# special-case individual apps (cosmic-monitor, cosmic-reader,
# cosmic-sound-theme) the way the previous version did — unstable's own
# module already installs all three as part of its normal package list.
#
# Mechanism: disabledModules removes nixos-25.11's own cosmic.nix from the
# evaluation entirely (rather than letting both versions contribute at
# once), imports brings in unstable's copy of that exact file, and the
# overlay redirects every cosmic-* package name it references to the
# matching unstable build — otherwise that imported file would still
# resolve pkgs.cosmic-comp et al. against this system's stable pkgs, which
# is the exact mismatch this is meant to avoid, and would fail outright on
# cosmic-app-library specifically since stable's pkgs has no such attribute
# at all.
#
# Checked before writing this, not assumed: read both the disabledModules
# target path and the greeter's own module (services/display-managers/
# cosmic-greeter.nix) — it just defaults to `pkgs.cosmic-greeter`, so the
# same overlay covers it too without a second disabledModules entry. All 30
# cosmic-related attribute names below were confirmed to exist in the
# pinned unstable tree before being listed — pkgs/by-name checked directly,
# not inferred from the module text alone.
#
# What I can't verify from here: whether disabledModules' string actually
# matches nixos-25.11's own internal module-list entry for this file at
# evaluation time — this is the documented, standard pattern for "replace
# one built-in module with a version from elsewhere," but I have no Nix
# install in this sandbox to confirm the match succeeds rather than
# silently leaving the stable module active alongside this one. Worth a
# `nixos-rebuild dry-build` and a check of `nixos-option services.
# desktopManager.cosmic` (or similar) to confirm only one copy is
# contributing, same caution as any override in this config I can't
# compile-test directly.
{ config, pkgs, lib, constants, ... }:

let
  # Same pin as before — real commit, real hash, not a floating branch
  # reference. Revisit periodically the same way: bump the rev, refetch,
  # NAR-hash the unpacked tree, update the hash below.
  unstableRev = "ef34387ddd751e1ab8857adf4676492d32eb24ec";

  unstableSrc = builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/${unstableRev}.tar.gz";
    sha256 = "sha256-eiEK7cKZORNEvX0GeF3RtNEF/JXhgf2RqSp3230q13E=";
  };

  pkgsUnstable = import unstableSrc {
    inherit (pkgs) system;
    config.allowUnfree = true;
  };

  # Every cosmic-related package name the unstable desktop-manager module
  # actually references — extracted directly from that module's source,
  # not guessed. Excludes cosmic-layouts/cosmic-themes, which appear in
  # that same file only as /share/ path strings, never as package
  # attributes.
  cosmicPackageNames = [
    "cosmic-app-library"
    "cosmic-applets"
    "cosmic-bg"
    "cosmic-comp"
    "cosmic-edit"
    "cosmic-files"
    "cosmic-greeter"
    "cosmic-icons"
    "cosmic-idle"
    "cosmic-initial-setup"
    "cosmic-launcher"
    "cosmic-monitor"
    "cosmic-notifications"
    "cosmic-osd"
    "cosmic-panel"
    "cosmic-player"
    "cosmic-randr"
    "cosmic-reader"
    "cosmic-screenshot"
    "cosmic-session"
    "cosmic-settings"
    "cosmic-settings-daemon"
    "cosmic-sound-theme"
    "cosmic-store"
    "cosmic-term"
    "cosmic-wallpapers"
    "cosmic-workspaces-epoch"
    "pop-icon-theme"
    "pop-launcher"
    "xdg-desktop-portal-cosmic"
  ];

  # First rebuild attempt with this file hit a real gap: unstable's
  # cosmic.nix sets security.polkit.enablePkexecWrapper, an option that
  # doesn't exist in 25.11's polkit module at all — evaluation failed with
  # "The option `security.polkit.enablePkexecWrapper' does not exist."
  #
  # Checked two other options from the same file that looked like they
  # might be similar gaps (services.graphical-desktop.enable, hardware.
  # system76.power-daemon.enable) — both turned out to be false alarms
  # caused by my own wrong file-path guesses on the first pass
  # (system76.nix vs the real system-76.nix, with a hyphen); both options
  # genuinely exist in 25.11 once checked against the correct path. Real
  # lesson from that: verify by content search, not by guessing a filename
  # and checking if it 404s — a 404 on a guessed path proves nothing.
  #
  # For the one gap that's real: diffed 25.11's and unstable's
  # security/polkit.nix directly before deciding how to handle it, rather
  # than assume swapping that module too would be safe. It's a much bigger
  # change than cosmic.nix's own diff — restructured wrapper mechanics,
  # new systemd hardening for u2f/yubico/fprintd/zfs PAM scenarios, a
  # different settings format entirely. Given how much effort went into
  # getting input-remapper's pkexec-based reader-service working earlier
  # in this config, swapping the whole polkit module risks regressing that
  # for a change with a much larger surface area than the one option this
  # actually needs. 25.11's polkit already sets up the pkexec wrapper
  # unconditionally, with no equivalent flag required — so the fix is
  # deleting the one line that references the option that doesn't exist,
  # not importing a newer module to make it exist.
  #
  # Applied by patching the imported file's text directly, evaluation-time
  # only (builtins.toFile + builtins.replaceStrings — no derivation gets
  # built during evaluation, so this doesn't turn into import-from-
  # derivation). The exact line being removed was confirmed to match
  # exactly once in the real file before this was written, and the
  # resulting security.polkit block (just `enable = true;`) checked to be
  # valid on its own — same shape 25.11's own original cosmic.nix used for
  # this exact option.
  cosmicModulePatched = builtins.toFile "cosmic-patched.nix" (
    builtins.replaceStrings
      [ "      enablePkexecWrapper = lib.mkDefault true;\n" ]
      [ "" ]
      (builtins.readFile "${unstableSrc}/nixos/modules/services/desktop-managers/cosmic.nix")
  );
in
{
  disabledModules = [ "services/desktop-managers/cosmic.nix" ];
  imports = [ cosmicModulePatched ];

  nixpkgs.overlays = [
    (final: prev: lib.genAttrs cosmicPackageNames (name: pkgsUnstable.${name}))
  ];

  services.desktopManager.cosmic.enable = true;

  # The module only includes cosmic-store (Cosmic's app store) when flatpak
  # is enabled — this is what "full-fledged" needs beyond the module's own
  # defaults, not a separate manual package addition.
  services.flatpak.enable = true;
}
