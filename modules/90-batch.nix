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

}
