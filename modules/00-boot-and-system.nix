# Boot, machine identity, locale, and swap. The stuff that's true before any
# service or desktop session gets involved.
{
  config,
  pkgs,
  lib,
  constants,
  ...
}: {
  ##############################################################################
  # BOOTLOADER — leave alone.
  # This machine boots systemd-boot. An earlier profile script suggested
  # GRUB; switching bootloaders is the one change that can make the box
  # unbootable with no easy recovery. Not worth it — this works.
  ##############################################################################
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = constants.bootGenerationsToKeep;

  networking.hostName = constants.hostName;
  networking.networkmanager.enable = true;

  time.timeZone = constants.timeZone;
  i18n.defaultLocale = constants.uiLocale;

  # Every LC_* category except messages/UI text follows the region locale
  # (German formatting for dates, numbers, currency, paper size, etc.); the
  # UI language itself stays on uiLocale via defaultLocale above. Built from
  # a list instead of nine repeated lines so the nine categories can't
  # quietly drift out of sync with each other.
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: constants.regionLocale);

  # No swap partition on this machine; zram costs nothing and needs none.
  zramSwap = {
    enable = true;
    memoryPercent = constants.zramMemoryPercent;
  };

  networking.firewall = {
    enable = true;
    # This allows both IPv4 and IPv6 ping responses
    allowPing = true;

    # Open the specific ports for your service here
    # allowedTCPPorts = [ 80 443 ];
    # allowedUDPPorts = [ 25565 ];
  };
}
