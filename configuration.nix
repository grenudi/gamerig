# gamerig — Ryzen 5 3600 / GTX 1080 (GP104, Pascal) / ASUS PRIME A320M-K
# Sunshine host for Moonlight + Steam with GE-Proton.
#
# Managed over SSH only: no monitor, no keyboard attached.
# Read the WARNING blocks before rebuilding.

{ config, pkgs, ... }:

let
  # On this channel (25.11, nixos-25.11) `nvidiaPackages.stable` IS 580.142 —
  # the last branch that supports Pascal. `legacy_580` does not exist as an
  # attribute here yet; it gets created only once stable moves past 580.
  # So: use stable, and assert below that it never silently drifts past it.
  nvidiaDriver = config.boot.kernelPackages.nvidiaPackages.stable;

  # The faked output: "DFP-0" to the nvidia X driver, "DVI-D-0" to xrandr.
  vdOutput = "DVI-D-0";

  # Sunshine exports the client's requested geometry to prep commands as
  # SUNSHINE_CLIENT_{WIDTH,HEIGHT,FPS}. xrandr can only select modes that
  # already exist, so this snaps the request to the nearest declared mode
  # rather than trying to invent timings at runtime.
  #
  # Exits 0 on no match on purpose: a failing prep command aborts the whole
  # stream, and a wrong-but-working resolution beats no stream at all.
  # One command that answers "is the virtual display right?" without you
  # having to hand it DISPLAY and XAUTHORITY first. Runs at login via the
  # vd-check user unit, so the verdict is in the journal before you ask.
  vdStatus = pkgs.writeShellScriptBin "vd-status" ''
    set -u
    XR="${pkgs.xorg.xrandr}/bin/xrandr"
    export DISPLAY="''${DISPLAY:-:0}"

    if [ -z "''${XAUTHORITY:-}" ]; then
      i=0
      while [ "$i" -lt 30 ]; do
        XAUTHORITY="$(ls -t /run/user/"$(id -u)"/xauth_* 2>/dev/null | head -1)"
        [ -n "''${XAUTHORITY:-}" ] && break
        i=$((i+1)); sleep 1
      done
      export XAUTHORITY
    fi

    i=0
    while [ "$i" -lt 30 ]; do
      "$XR" --query >/dev/null 2>&1 && break
      i=$((i+1)); sleep 1
    done

    if ! Q="$("$XR" --query 2>&1)"; then
      echo "vd-status: cannot reach X on $DISPLAY — display manager may have failed"
      exit 1
    fi

    echo "vd-status: $(printf '%s\n' "$Q" | grep -m1 ' connected' || echo 'NO CONNECTED OUTPUT')"
    echo "vd-status: screen: $(printf '%s\n' "$Q" | grep -m1 '^Screen')"

    missing=0
    for m in 2560x1440_144 2560x1440_120 2560x1440_60 \
             1920x1080_144 1920x1080_120 1920x1080_60; do
      if printf '%s\n' "$Q" | grep -qw -- "$m"; then
        echo "vd-status:   ok      $m"
      else
        echo "vd-status:   MISSING $m"
        missing=$((missing+1))
      fi
    done

    if [ "$missing" -gt 0 ]; then
      echo "vd-status: $missing mode(s) rejected by the driver."
      echo "vd-status: the 1440p high-refresh modes need >330MHz, above DVI dual-link."
      echo "vd-status: change ConnectedMonitor DFP-0 -> DFP-1 (HDMI-0) to get them,"
      echo "vd-status: then: sudo systemctl restart display-manager"
    else
      echo "vd-status: all six modes available"
    fi
  '';

  setRes = pkgs.writeShellScriptBin "sunshine-setres" ''
    set -u
    W="''${SUNSHINE_CLIENT_WIDTH:-1920}"
    H="''${SUNSHINE_CLIENT_HEIGHT:-1080}"
    F="''${SUNSHINE_CLIENT_FPS:-60}"

    export DISPLAY="''${DISPLAY:-:0}"
    if [ -z "''${XAUTHORITY:-}" ]; then
      XAUTHORITY="$(ls -t /run/user/"$(id -u)"/xauth_* 2>/dev/null | head -1)"
      export XAUTHORITY
    fi

    XR="${pkgs.xorg.xrandr}/bin/xrandr"
    AVAIL="$("$XR" --query)"

    mode=""
    for cand in "''${W}x''${H}_''${F}" "''${W}x''${H}_144" "''${W}x''${H}_120" \
                "''${W}x''${H}_60" "1920x1080_60"; do
      if printf '%s\n' "$AVAIL" | grep -qw -- "$cand"; then mode="$cand"; break; fi
    done

    if [ -z "$mode" ]; then
      echo "sunshine-setres: nothing declared matches ''${W}x''${H}@''${F}Hz, leaving display as-is"
      exit 0
    fi

    echo "sunshine-setres: client requested ''${W}x''${H}@''${F} -> using $mode"
    "$XR" --output "${vdOutput}" --mode "$mode" --primary
  '';

  undoRes = pkgs.writeShellScriptBin "sunshine-undores" ''
    set -u
    export DISPLAY="''${DISPLAY:-:0}"
    if [ -z "''${XAUTHORITY:-}" ]; then
      XAUTHORITY="$(ls -t /run/user/"$(id -u)"/xauth_* 2>/dev/null | head -1)"
      export XAUTHORITY
    fi
    XR="${pkgs.xorg.xrandr}/bin/xrandr"
    for cand in 2560x1440_60 1920x1080_60; do
      if "$XR" --query | grep -qw -- "$cand"; then
        "$XR" --output "${vdOutput}" --mode "$cand" --primary
        exit 0
      fi
    done
  '';
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  ############################################################################
  # BOOTLOADER — DO NOT CHANGE THIS REMOTELY
  #
  # Your create-profile.sh decided "Desktop — no battery -> bootLoader = grub".
  # This machine is currently booting via systemd-boot. Switching bootloaders
  # on a box with no monitor and no keyboard is the one change that can end
  # your access permanently: if GRUB installs wrong, you cannot see the boot
  # menu, cannot pick an older generation, and cannot get to a rescue shell.
  #
  # Leave this alone until you are physically in front of the machine.
  ############################################################################
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 20;

  ############################################################################
  # ALSO FROM THE PROFILE SCRIPT: "Root UUID: NOT DETECTED / Boot UUID: NOT
  # DETECTED". The hardware-configuration.nix that nixos-generate-config just
  # wrote does contain the real UUIDs. Before any rebuild, confirm:
  #     grep -A3 'fileSystems' ./hardware-configuration.nix
  #     lsblk -f
  # A profile.nix that overrides these with placeholders = unbootable machine.
  ############################################################################

  networking.hostName = "gamerig";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  ############################################################################
  # NVIDIA — GTX 1080 is Pascal. This block is not optional.
  #
  # The 580 branch is the LAST one that supports Maxwell/Pascal/Volta. The 590+
  # branches refuse the card outright ("NVRM: No NVIDIA GPU found" in dmesg),
  # which on a headless box means no display, no session, no Sunshine, and no
  # obvious reason why. On this channel `stable` happens to be 580.142, so we
  # use it — guarded by the assertion below, which is what actually pins us.
  ############################################################################
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    package = nvidiaDriver;
    # Pascal has NO open-kernel-module support. Must stay false.
    open = false;
    modesetting.enable = true;
    nvidiaSettings = true;
    # Keeps the driver initialised even with no X client attached — helps a
    # headless box come back cleanly.
    nvidiaPersistenced = true;
  };

  # Tripwire. A channel update that moves `stable` onto 590+ would drop this
  # card entirely — the driver logs "No NVIDIA GPU found" and you get no
  # display, no session, no Sunshine, over SSH only, with nothing obviously
  # wrong in the config. Turn that into a build-time failure instead.
  assertions = [
    {
      assertion = builtins.compareVersions nvidiaDriver.version "581" < 0;
      message = ''
        nvidiaPackages.stable is now ${nvidiaDriver.version}, past the 580 branch.
        The GTX 1080 (GP104, Pascal) is unsupported beyond 580.xx. Switch to
        nvidiaPackages.legacy_580 if it now exists on this channel, or hold the
        driver at 580 before rebuilding this machine.
      '';
    }
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # required by Steam/Proton
  };

  ############################################################################
  # DESKTOP — deliberately X11, not Wayland.
  #
  # Reasons, specific to this machine:
  #   * Sunshine's own headless guide is Xorg+NVIDIA and uses the driver's
  #     ConnectedMonitor/CustomEDID options to fake a display (see STAGE 2).
  #   * X11 capture needs no CAP_SYS_ADMIN, which sidesteps both the reported
  #     25.11 capSysAdmin crash and the "prep commands run as root" problem.
  #   * Pascal + Wayland + Sunshine KMS grab is the fragile combination, and
  #     fragile is expensive when you can't reach the power button.
  # Switch to "plasma" later if you want, once you have physical access.
  ############################################################################
  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;
  services.displayManager.defaultSession = "plasmax11";

  # Sunshine is a *user* systemd unit bound to graphical-session.target, so
  # something has to be logged in for it to exist at all.
  services.displayManager.autoLogin = {
    enable = true;
    user = "_"; # yes, the username really is "_"
  };

  ############################################################################
  # STAGE 2 — VIRTUAL DISPLAY
  #
  # All seven outputs read "disconnected", so nvidia settles on a 640x480
  # virtual screen. ConnectedMonitor lies to the driver about DFP-0 being
  # attached; the Monitor section supplies the timings that would normally
  # come from an EDID; ModeValidation stops the driver rejecting them for
  # having no EDID to check against.
  #
  # DFP-0 is DVI-D-0 (confirmed via `nvidia-settings -q dpys`). DVI needs no
  # link training, which makes it the most forgiving connector to fake. If it
  # misbehaves, DFP-1 is HDMI-0 and DFP-2 is HDMI-1.
  #
  # AllowEmptyInitialConfiguration deliberately stays: if the forced monitor
  # fails to validate, X still starts at 640x480 instead of refusing to start.
  # That keeps this change recoverable over SSH.
  ############################################################################
  services.xserver.deviceSection = ''
    Option "AllowEmptyInitialConfiguration"
    Option "ConnectedMonitor" "DFP-0"
    Option "ModeValidation" "AllowNonEdidModes, NoEdidMaxPClkCheck, NoMaxPClkCheck, NoHorizSyncCheck, NoVertRefreshCheck, NoDFPNativeResolutionCheck, NoDualLinkDVICheck, NoDisplayPortBandwidthCheck, NoVirtualSizeCheck, NoTotalSizeCheck"
    # A faked monitor reports 0mm x 0mm, so the driver cannot compute DPI and
    # falls back to something odd. Pin it or Plasma's UI scaling looks wrong.
    Option "DPI" "96 x 96"
  '';

  # CVT reduced-blanking timings, computed rather than copied off a forum.
  # Each mode NAME encodes its refresh rate, and that is what sunshine-setres
  # matches against — do not rename them without updating that script.
  #
  # Blanking is squeezed to CVT's minimum (vtotal = vactive + 14) rather than
  # standard reduced blanking. There is no real monitor to satisfy, so the
  # only thing blanking costs us is pixel clock.
  #
  # The pixel clock below is SOLVED for the labeled Hz, not rounded to a
  # 0.25MHz step. That distinction matters and is worth spelling out, because
  # an earlier revision of this file got it wrong: CVT's convention rounds
  # the clock to a "cable-friendly" 0.25MHz step and accepts whatever refresh
  # falls out — for 1920x1080_60 that was 136.50MHz, which computes to
  # 59.988Hz, not 60. Software reads that as "59.99", and Sunshine's
  # prep-command negotiation, KWin's compositor timing, and anything doing
  # frame pacing all inherit that drift. There is no real cable here, so
  # "round MHz" buys nothing — solving pclk = Hz * htotal * vtotal exactly
  # (to 6 decimals) costs nothing either and lands on the labeled rate to
  # 9 decimal places. Do this arithmetic yourself if you ever add a mode:
  # rounding the clock is the one mistake that silently breaks "exact Hz".
  #
  #   mode              pclk (exact)   DVI-DL 330MHz    HDMI 2.0 600MHz
  #   2560x1440_144    569.502720        over               ok
  #   2560x1440_120    474.585600        over               ok
  #   2560x1440_60     237.292800        ok                 ok
  #   1920x1080_144    327.674880        ok (+2.3MHz only)  ok
  #   1920x1080_120    273.062400        ok                 ok
  #   1920x1080_60     136.531200        ok                 ok
  #
  # So on DFP-0 (DVI-D) four of six are within the real connector limit, and
  # 1920x1080_144 clears it by just 2.3MHz — thin enough that it only works
  # because NoMaxPClkCheck is bypassing the real validation, not because it
  # would survive on an actual DVI cable. If vd-check reports a 1440p
  # high-refresh mode MISSING at boot, change ConnectedMonitor to DFP-1
  # (HDMI-0) — every mode fits there — and restart display-manager. DFP-0
  # stays the default only because it is the connector already proven to
  # force-enable on this card.
  #
  # xrandr --query may also show OTHER "1920x1080" and similar entries at
  # refresh rates like 59.93/59.96/60.01 that we never declared. That is the
  # nvidia driver auto-populating a standard GTF/CVT mode pool because
  # ConnectedMonitor has no real EDID and HorizSync/VertRefresh below are
  # wide open. Harmless clutter, not a bug: sunshine-setres matches the full
  # literal name ("1920x1080_60"), so it can never select one of those by
  # accident. Safe to ignore when eyeballing the mode list.
  services.xserver.monitorSection = ''
    HorizSync 28.0 - 400.0
    VertRefresh 48.0 - 165.0
    Modeline "2560x1440_144" 569.502720  2560 2608 2640 2720  1440 1443 1448 1454 +hsync -vsync
    Modeline "2560x1440_120" 474.585600  2560 2608 2640 2720  1440 1443 1448 1454 +hsync -vsync
    Modeline "2560x1440_60"  237.292800  2560 2608 2640 2720  1440 1443 1448 1454 +hsync -vsync
    Modeline "1920x1080_144" 327.674880  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
    Modeline "1920x1080_120" 273.062400  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
    Modeline "1920x1080_60"  136.531200  1920 1968 2000 2080  1080 1083 1088 1094 +hsync -vsync
  '';

  # Virtual is the framebuffer, and it is FIXED at X startup: xrandr can
  # shrink the screen within it but never grow past it. So it has to be the
  # largest mode you will ever select. Costs about 15 MB of VRAM.
  #
  # The first entry in resolutions deliberately equals Virtual. If the boot
  # mode were smaller, the root window would stay 2560x1440 while only part
  # was scanned out — and Sunshine captures the root window, so you would
  # stream a 1440p frame with the desktop sitting in one corner of it.
  services.xserver.resolutions = [
    { x = 2560; y = 1440; }
    { x = 1920; y = 1080; }
  ];
  services.xserver.virtualScreen = { x = 2560; y = 1440; };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.printing.enable = true;

  services.openssh.enable = true;
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.users._ = {
    isNormalUser = true;
    description = "_";
    # "uinput" lets Sunshine create the virtual mouse/keyboard/gamepad that
    # Moonlight's input events are injected through.
    extraGroups = [ "networkmanager" "wheel" "uinput" ];
    packages = with pkgs; [
      kdePackages.kate
    ];
  };

  programs.firefox.enable = true;
  nixpkgs.config.allowUnfree = true;

  ############################################################################
  # DESKTOP UI SCALE — outside KScreen entirely.
  #
  # kscreen-doctor's per-output scale is a confirmed no-op on DVI-D-0 (tested
  # live at 1.25 and 1.4, zero effect either time) — not a persistence issue,
  # KWin genuinely isn't scaling this output. These two env vars sidestep
  # that whole layer: they're read once by each app at launch, with no
  # dependency on output identity/EDID/KScreen at all.
  #
  # Confirmed working end-to-end: set via `systemctl --user set-environment`
  # + `systemctl --user restart plasma-kwin_x11.service`, both content
  # (Kate) and decorations (KWin/Breeze) scaled correctly. 1.15 chosen to
  # taste, judged by streaming to the laptop.
  #
  #   QT_SCALE_FACTOR   every Qt app — plasmashell, kwin, System Settings,
  #                     Dolphin, Konsole, Kate. This is what actually makes
  #                     "the desktop" look normal-sized.
  #   GDK_DPI_SCALE     GTK apps' font/DPI scaling — covers Firefox. GTK3's
  #                     X11 backend only does clean INTEGER scaling for the
  #                     rest of the UI (GDK_SCALE), so Firefox chrome may
  #                     still look a touch small at 1.15x; its own
  #                     about:config layout.css.devPixelsPerPx is the precise
  #                     lever there if it bothers you.
  #
  # Read once at process start, so this needs a fresh login to apply to
  # plasmashell/kwin themselves — a reboot after deploying covers that. To
  # test a new number before committing to that, launch one new Qt app with
  # it set inline and see if the window is visibly bigger:
  #   QT_SCALE_FACTOR=1.15 kate
  #
  # Games are excluded, and not by luck: both vars are read only by
  # processes that link Qt or GTK and initialize the toolkit. Game engines
  # render straight to Vulkan/DXVK, never touching either toolkit, so the
  # variable sits in their environment (inherited from this session, same as
  # every process gets it) completely unread — there's no toolkit init to
  # trigger it. Steam's own client UI isn't Qt-based either, so it's
  # unaffected the same way. Session-wide is what makes "desktop but not
  # games" work here, not an exception carved out for Steam specifically.
  #
  # Escape hatch, if some game's bundled launcher/mod-tool ever turns out to
  # be the rare Qt-based exception: Steam -> that game -> Properties ->
  # Launch Options ->
  #   QT_SCALE_FACTOR=1 GDK_DPI_SCALE=1 %command%
  # forces it back to unscaled for that one title without touching this file.
  environment.sessionVariables = {
    QT_SCALE_FACTOR = "1.15";
    GDK_DPI_SCALE = "1.15";
  };

  ############################################################################
  # GAMING
  ############################################################################
  programs.steam = {
    enable = true;
    # GE-Proton, declaratively. Shows up in Steam under
    # Properties -> Compatibility -> "GE-Proton…" with no ProtonUp needed.
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    protontricks.enable = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  programs.gamemode.enable = true;

  # Several Proton titles (anything Unreal-ish, plus DX12 games) exhaust the
  # default mmap count and crash on launch.
  boot.kernel.sysctl."vm.max_map_count" = 2147483642;

  # Your profile script found no swap. Proton shader compilation and Steam
  # downloads both like headroom; zram costs nothing and needs no partition.
  zramSwap = {
    enable = true;
    memoryPercent = 25; # 32 GB installed, so ~8 GB compressed is plenty
  };

  ############################################################################
  # SUNSHINE
  #
  # No capSysAdmin: it is only needed for DRM/KMS capture on Wayland, and this
  # box runs X11. Leaving it off also keeps prep-commands running as your user.
  ############################################################################
  services.sunshine = {
    enable = true;
    autoStart = true;
    openFirewall = true;

    # Without this, h264_nvenc IS built in but dies at runtime with
    # "Cannot load libcuda.so.1", and Sunshine silently falls through
    # nvenc -> vaapi -> libx264 (software). Two separate things are missing:
    #   1. SUNSHINE_ENABLE_CUDA, forced off when cudaSupport = false
    #   2. the postFixup guarded by cudaSupport, which is what actually puts
    #      /run/opengl-driver/lib on the binary's runpath so libcuda resolves
    # cudaPackages is pinned to 12.8 (the current default on this channel) on
    # purpose: CUDA 13 removed offline compilation for sm_61, and the GTX 1080
    # is sm_61. A channel bump to 13.x would break NVENC, not just this build.
    package = pkgs.sunshine.override {
      cudaSupport = true;
      cudaPackages = pkgs.cudaPackages_12_8;
    };

    # Sunshine runs these around every stream, with the client's requested
    # geometry in the environment. This is what makes one virtual output
    # behave like "1080p60 for the laptop, 1440p144 for the other machine" —
    # there is no VRR here, just a mode switch per session.
    #
    # Runs as your user inside the graphical session, so it inherits DISPLAY
    # and XAUTHORITY. capSysAdmin is off, which is partly why: with it on,
    # prep commands run as root and cannot reach your X session.
    settings = {
      # Force X11 capture. Enabling cudaSupport above (for NVENC) also made
      # NvFBC available, and Sunshine's autodetect now prefers it — NvFBC
      # captures GPU-to-GPU with no CPU readback, normally a real latency win.
      # On THIS box it isn't stable: the log shows a repeating
      #   "Couldn't release NvFBC context ... capture session must be
      #    recreated" every 30-90s, and each recreation re-detects the
      #   "Virtual Desktop" size — sometimes correctly (1920x1080), sometimes
      #   as 1920x1440 (our virtualScreen height glued to the wrong width).
      # That is very plausibly the actual source of hitches on scene changes,
      # separate from anything codec-related: every recreation is a real
      # capture interruption, and it is retiming the stream's geometry
      # mid-session. Root cause looks specific to NvFBC + a Virtual canvas
      # larger than the active mode (exactly our headless multi-resolution
      # setup) — X11 capture never showed this in any earlier test in this
      # config's history. Forcing it back is a stability-over-peak-latency
      # trade, made deliberately: a few ms of theoretical NvFBC advantage is
      # worthless against a recurring stall. Revisit if upstream fixes this.
      capture = "x11";

      # TEMPORARY, for the drag/unminimize freeze investigation. At the
      # default (2, info) Sunshine logs almost nothing during steady-state
      # streaming — there's nothing to correlate against a stutter. 1 (debug)
      # trades some log volume for that visibility; 0 (verbose/all) is the
      # docs' own next warning ("may negatively affect streaming
      # performance") so deliberately not going there for a
      # performance-sensitive diagnosis. Revert to 2 once this is solved —
      # search for this comment when it's time.
      min_log_level = 1;

      global_prep_cmd = builtins.toJSON [
        {
          "do" = "${setRes}/bin/sunshine-setres";
          "undo" = "${undoRes}/bin/sunshine-undores";
        }
      ];
    };
  };

  # Runs once per graphical session and writes the verdict to the journal.
  # After a reboot:  journalctl --user -u vd-check -b
  systemd.user.services.vd-check = {
    description = "Report virtual display mode inventory";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${vdStatus}/bin/vd-status";
    };
  };

  # KDE's Display Configuration scale slider, and kscreen-doctor's "scale"
  # subcommand directly, both proved to be no-ops on this output (tested
  # live: output.DVI-D-0.scale.1.25 and .1.4, zero visible change either
  # time). That rules out "just a persistence problem" — KWin isn't treating
  # this output as scale-capable at all, plausibly because, like everything
  # else about it, there is no EDID behind it. Fix is below, outside KScreen
  # entirely: environment.sessionVariables.

  # Creates the uinput group and loads the kernel module.
  # Redundant on 26.05+, still required on 25.11.
  hardware.uinput.enable = true;

  environment.systemPackages = with pkgs; [
    vscodium
    btop
    htop
    furmark
    mangohud
    protonup-qt
    tmux          # rebuild inside this, always
    pciutils
    lm_sensors
    nvtopPackages.nvidia
    kdePackages.kconfig   # provides kwriteconfig6 / kreadconfig6
    xorg.xrandr           # for testing mode switches by hand
    vdStatus              # vd-status — one-shot virtual display health check
    setRes                # sunshine-setres — same script Sunshine calls
    undoRes               # sunshine-undores
    # sunshine — omitted on purpose: services.sunshine installs it already.
  ];

  ############################################################################
  ############################################################################
  # NEVER LET THE FAKE DISPLAY BLANK.
  #
  # Once DPMS blanks a faked output the driver drops the CRTC and will not
  # bring it back without a reboot — Sunshine answers 503 and you need the
  # power button you do not have. KDE reads these as system defaults from
  # /etc/xdg, so new users and fresh sessions inherit them.
  #
  # Caveat: ~/.config wins over /etc/xdg. If a session already wrote those
  # files, run the kwriteconfig6 equivalents once for that user too:
  #   kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false
  #   kwriteconfig6 --file powermanagementprofilesrc \
  #     --group AC --group DPMSControl --key idleTime 0
  #
  # plasma-manager would fold all of this into the flake declaratively.
  ############################################################################
  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  environment.etc."xdg/powermanagementprofilesrc".text = ''
    [AC][DPMSControl]
    idleTime=0
    lockBeforeTurnOff=0

    [AC][DimDisplay]
    idleTime=0

    [AC][SuspendSession]
    idleTime=0
    suspendType=0
  '';

  system.stateVersion = "25.11"; # Did you read the comment?

}
