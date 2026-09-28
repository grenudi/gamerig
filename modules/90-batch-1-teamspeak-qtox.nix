# ── BATCH FILE ──────────────────────────────────────────────────────────
# Everything new goes here from now on. Don't sort it into one of the
# purpose-named files above — figuring out "which file does this setting
# belong in" every single time is exactly the overhead this file exists to
# remove. Add options directly below; split something out into its own
# module later only if this file gets big enough that YOU want to, not
# because it's expected.
#
# This is imported last (90-), so if something you add here needs to WIN
# over a setting from an earlier module, wrap the value in `lib.mkForce`:
#
#   services.foo.enable = lib.mkForce false;
#
# Importing this file last is not enough on its own to make that happen —
# the module system merges by option type, not "last file wins", so two
# plain conflicting definitions of the same option are a build-time error,
# not a silent override. `lib.mkForce` (or `lib.mkOverride <priority>` for
# finer control) is what actually makes a later definition win. If you're
# not overriding anything that already has a value elsewhere, you don't need
# it — a brand new option just sets normally, no wrapper required.
#
# `constants` is available here exactly like every other module — pull
# values from ../constants.nix rather than repeating a literal that's
# already there, and add new ones there if they'll matter in more than one
# place.
{ config, pkgs, lib, constants, ... }:

{
  # teamspeak3, not teamspeak6-client: nixpkgs' own package.nix forces
  # `QT_QPA_PLATFORM xcb` on the 3.x client with the comment "wayland is
  # currently broken, remove when TS3 fixes that" — meaning it already runs
  # under XWayland regardless of the session being native Wayland
  # (20-desktop-session.nix). That matters beyond just rendering: Wayland's
  # security model blocks apps from reading keyboard input while
  # unfocused, which is exactly what push-to-talk needs, and this is the
  # documented fix for it. teamspeak6-client (currently 6.0.0-beta3.2) has
  # no such override in its nixpkgs derivation, so there's no reason to
  # expect its PTT works the same way under this session — untested by me,
  # not recommended by default.
  #
  # The cost of that choice: TS3 depends on qt5.qtwebengine, which nixpkgs
  # flags insecure — unmaintained since April 2025, missing Chromium fixes
  # through 138, including one (CVE-2025-6558) confirmed exploited in the
  # wild. This is a real, standing risk for however TS3 uses it (almost
  # certainly rendering server/channel descriptions), not a formality —
  # weigh it against only connecting to servers you actually trust.
  #
  # To switch to teamspeak6-client instead — sidesteps this specific
  # insecure-package error entirely (qtwebengine isn't in its dependency
  # list at all) but its Wayland/PTT behavior is unverified, and it's still
  # beta — replace pkgs.teamspeak3 below and drop the
  # permittedInsecurePackages line, since it becomes unnecessary.
  nixpkgs.config.permittedInsecurePackages = [
    "qtwebengine-5.15.19"
  ];

  environment.systemPackages = [
    pkgs.teamspeak3
  ];
}
