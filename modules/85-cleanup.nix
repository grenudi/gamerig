# Nix store housekeeping, three stages, once a week, each given time to
# finish before the next starts:
#
#   Sun 23:45  prune /nix/var/nix/profiles/system down to constants.
#              bootGenerationsToKeep generations
#   Mon 00:00  nix.gc            — now actually frees the store paths only
#                                   those old generations were keeping alive
#   Mon 01:00  nix.optimise      — hardlinks identical files across whatever
#                                   is left
#
# Verified against nixpkgs' own source before writing this, because it
# changes what this module needs to do: boot.loader.systemd-boot.
# configurationLimit (00-boot-and-system.nix) only prunes the kernel/initrd
# copies on the /boot ESP partition — that's systemd-boot-builder.py's
# remove_old_entries, and it never touches /nix/var/nix/profiles/system or
# acts as a GC root. Without the pruning stage below, garbage collection
# would still see every old generation as "in use" via that profile and
# free almost nothing — configurationLimit alone does not give you "keep N
# backups" in any disk-space sense, only a bounded boot menu.
{ config, pkgs, lib, constants, ... }:

{
  systemd.services.nixos-generation-cleanup = {
    description = "Prune old NixOS system generations";
    # Syntax confirmed against the Nix manual's own delete-generations page:
    # --delete-generations +N keeps the last N generations plus any newer
    # than the currently active one, and deletes the rest.
    script = ''
      exec ${config.nix.package}/bin/nix-env \
        --delete-generations "+${toString constants.bootGenerationsToKeep}" \
        --profile /nix/var/nix/profiles/system
    '';
    serviceConfig.Type = "oneshot";
    startAt = "Sun 23:45";
    restartIfChanged = false;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly"; # systemd shorthand for Mon 00:00 — after pruning above
  };

  nix.optimise = {
    automatic = true;
    dates = "Mon 01:00"; # an hour after gc, so gc has fully settled first
  };
}
