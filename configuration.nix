# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ inputs, outputs, lib, config, pkgs, system, ... }:
let
  csystem = system;
  spicePkgs = inputs.spicetify-nix.legacyPackages.${system};
  kernelPkg = pkgs.linuxKernel.packagesFor (
    pkgs.cachyosKernels.linux-cachyos-latest.override rec {
      pname = "linux-cachyos-latest-${cpusched}-lto-${lto}-opt-${processorOpt}";
      cpusched = "bore";
      lto = "full";
      bbr3 = true;
      processorOpt = "native";
    }
  );
in {
  nixpkgs = {
    overlays = [
      outputs.overlays.unstable-packages
      outputs.overlays.custom-packages
      outputs.overlays.master-packages
      inputs.cachy-kernel.overlays.default
    ];
    config = {
      allowUnfree = true;
    };
  };

  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./custom
    ];

  # Set swappiness
  boot.kernel.sysctl = { "vm.swappiness" = 134; };

  # Kernel Packages
  boot.kernelPackages = kernelPkg;

  # Load amdgpu kernel module
  boot.initrd.kernelModules = [ "amdgpu" ];
  #
  boot.kernelParams = [ "usbcore.autosuspend=-1" ];

  # Load nvidia kernel module
  # boot.initrd.kernelModules = [ "nvidia" ];
  # boot.kernelParams = [ "module_blacklist=amdgpu" "usbcore.autosuspend=-1" ];

  boot.kernelModules = [ "ntsync" ];


  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 6;

  # Store docs on system
  documentation = {
    enable = true;
    nixos.enable = true;
    man = {
      enable = true;
      mandoc.enable = true;
      man-db.enable = false;
    };
    dev.enable = true;
  };


  # Add in other fileSystems
  fileSystems."/mnt/H" =
    { device = "/dev/disk/by-label/ssd";
      fsType = "ext4";
      options = [ "relatime" "commit=60" "nofail" ];
    };
  fileSystems."/mnt/D" =
    { device = "/dev/disk/by-label/hdd";
      fsType = "ext4";
      options = [ "relatime" "commit=60" "nofail" ];
    };
  fileSystems."/mnt/G" =
   { device = "/dev/disk/by-label/bhdd";
     fsType = "ext4";
     options = [ "relatime" "commit=60" "nofail" ];
   };
  fileSystems."/export/Media/Movies" =
   { device = "/mnt/G/Plex/Media/Movies";
     depends = [
     "/mnt/G"
     ];
     fsType = "none";
     options = [ "bind" ];
   };
  fileSystems."/export/Media/TV" =
   { device = "/mnt/G/Plex/Media/TV";
     depends = [
     "/mnt/G"
     ];
     fsType = "none";
     options = [ "bind" ];
   };

  # Define your hostname.
  networking.hostName = "nixos";
  networking.extraHosts = "0.0.0.0 paradise-s1.battleye.com
0.0.0.0 test-s1.battleye.com
0.0.0.0 paradiseenhanced-s1.battleye.com";

  # Enable networking
  networking.networkmanager.enable = true;

  # Enable bluetooth
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings = {
    general = {
      ControllerMode = "dual";
    };
  };

  # Enable AMD Drivers
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs.unstable; [
      rocmPackages.clr.icd
      # Nvidia specific
      # libvdpau-va-gl
      # libva-vdpau-driver
    ];
  };

  # Enable Nvidia Drivers
  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = pkgs.master.linuxPackages.nvidiaPackages.production.version;
      sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
      sha256_aarch64 = "sha256-h30YwEDEoCJG7wpY3zQ9xgajWTrbn8NCvEnm/Tb4vfI=";
      openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
      settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
      persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
    };
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
  };


  # Set your time zone.
  time.timeZone = "America/New_York";
  # time.timeZone = "Asia/Dubai";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.rc = {
    isNormalUser = true;
    description = "rc";
    extraGroups = [ "networkmanager" "wheel" "kvm" "input" "gamemode" "docker" "plocate" "comfyui" "hermes" ];
    useDefaultShell = true;
    shell = pkgs.unstable.zsh;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs.unstable; [

    # General Purpose
    vim
    foot
    gparted
    pavucontrol
    appimage-run
    rsync
    busybox
    btop
    papirus-icon-theme
    # parsec-bin
    pulseaudio
    nethogs

    # Hyprland specific
    pkgs.master.nwg-displays
    networkmanagerapplet
    wlogout
    hyprcursor
    xcur2png
    hyprpolkitagent

    # Browser
    inputs.zen-twilight.packages.${csystem}.zen-browser
    google-chrome


    # Rebind Caps Lock
    pkgs.unstable.input-remapper


    # Useful KDE Packages
    kdePackages.qtwayland
    kdePackages.qtsvg


    (python313.withPackages (python-pkgs: [
      python-pkgs.pip
      python-pkgs.pandas
      python-pkgs.numpy
      python-pkgs.requests
      python-pkgs.scipy
      python-pkgs.matplotlib
      python-pkgs.pygobject3
      python-pkgs.keyboard
      python-pkgs.pyqt6
      python-pkgs.pyqtdarktheme
      python-pkgs.scikit-learn
      python-pkgs.seaborn
      python-pkgs.tensorflow
      python-pkgs.torch
      python-pkgs.cvxpy
      python-pkgs.python-lsp-server
    ]))

    # Dev Packages
    valgrind
    kdbg
    gnumake
    gcc
    gdb
    scanmem
    git-lfs
    nix-prefetch-git
    aseprite
    perf

    # Installing wine here doesn't give conflicts for some reason
    wineWow64Packages.stableFull
    winetricks

    (pkgs.writeShellScriptBin "wine64" ''
      exec ${pkgs.unstable.wineWow64Packages.stableFull}/bin/wine "$@"
    '')


    # for thunar
    gvfs
    # Archive backends for thunar
    binutils
    bzip2
    cpio
    gzip
    lhasa
    lrzip
    lz4
    lzip
    lzop
    p7zip
    unrar
    unzip
    xz
    zip
    zstd

    # Nvidia specific
    egl-wayland

    # AI
    (pkgs.master.llama-cpp-vulkan.overrideAttrs(final: prev: {
      patches = (prev.patches or []) ++ [
	./patches/llama-cpp-system-shaderc.patch
      ];

      cmakeFlags = (prev.cmakeFlags or []) ++ [
	"-DGGML_VULKAN_USE_SYSTEM_SHADERC=ON"
      ];
      preConfigure = (prev.preConfigure or "") + ''
	export PKG_CONFIG_PATH="${pkgs.master.shaderc.dev}/lib/pkgconfig:$PKG_CONFIG_PATH"
      '';
    }))
    pkgs.master.claude-code
    (symlinkJoin {
      name = "claude";
      paths = [ pkgs.master.claude-code ];
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
	wrapProgram $out/bin/claude \
	  --prefix PATH : ${lib.makeBinPath [ pkgs.mullvad-vpn ]} \
	  --run "${pkgs.mullvad-vpn}/bin/mullvad-exclude"
      '';
    })
    pkgs.master.mullvad-compass
    pkgs.master.plex-desktop
    pkgs.unstable.nftables
  ];
  # Add dev outputs from packages as well (for development packages)
  environment.extraOutputsToInstall = [ "dev" ];

  # Fonts
  fonts.fontDir.enable = true;
  fonts.enableDefaultPackages = true;
  fonts.fontconfig.enable = true;
  fonts.fontconfig.defaultFonts.monospace = [
	"Hack"
  ];

  fonts.packages = with pkgs.unstable; [
    nerd-fonts.fira-code
    nerd-fonts.hack
    cantarell-fonts
    noto-fonts
    noto-fonts-cjk-sans
  ];



  # Enable flakes
  nix = {
    package = pkgs.unstable.nix;
    extraOptions = "
      experimental-features = nix-command flakes
      trusted-users = root rc
      extra-substituters = https://devenv.cachix.org
      extra-trusted-public-keys = devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=
    ";
    optimise.automatic = true;
    settings.auto-optimise-store = true;
  };

  # Set performance mode
  powerManagement.cpuFreqGovernor = "performance";
  powerManagement.powertop.enable = true;


  # Security
  security.polkit.enable = true;
  security.rtkit.enable = true;


  # Udisks
  services.udisks2.enable = true;

  # Enable greetd for tuigreet
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
	command = "${pkgs.unstable.tuigreet}/bin/tuigreet --asterisks --time-format \"%A %d, %B %Y\" -r --remember-session --sessions ${pkgs.unstable.hyprland}/share/wayland-sessions";
	user = "greeter";
      };
    };
  };


  # Add UPower
  services.upower.enable = true;
  services.cpupower-gui.enable = true;

  services.locate = {
    enable = true;
    package = pkgs.unstable.plocate;
    interval = "hourly";
  };

  # Audio
  services.pipewire = {
    package = pkgs.unstable.pipewire;
    enable = true;
    audio.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber = {
      enable = true;
      package = pkgs.unstable.wireplumber;
    };
    extraConfig.pipewire = {
      context.properties = {
      default.clock.rate = 48000;
      };
      extraConfig."11-bluetooth-policy" = {
	"wireplumber.settings" = {
	"bluetooth.autoswitch-to-headset-profile" = false;
	};
      };
    };
  };

  # Things now show up in bin properly
  services.envfs.enable = true;

  # Enable NFS
  services.nfs.server = {
    enable = true;
    exports = ''
    /export		    192.168.1.15(fsid=0,nohide,insecure,no_subtree_check)
    /export/Media	    192.168.1.15(fsid=0,nohide,insecure,no_subtree_check)
    /export/Media/TV	    192.168.1.15(fsid=0,nohide,insecure,no_subtree_check)
    /export/Media/Movies    192.168.1.15(fsid=0,nohide,insecure,no_subtree_check)
    '';
    lockdPort = 4001;
    mountdPort = 4002;
    statdPort = 4000;
  };

  # Enable Plex
  services.plex = {
    enable = true;
    openFirewall = true;
  };


  systemd.services.plex.serviceConfig = {
      ExecStart = lib.mkForce (
        "/run/wrappers/bin/mullvad-exclude ${pkgs.bash}/bin/bash -c " +
        "'LD_LIBRARY_PATH=\${LD_LIBRARY_PATH:-/run/opengl-driver/lib} exec ${config.services.plex.package}/bin/plexmediaserver'"
      );

    NoNewPrivileges = lib.mkForce false;
    ProtectSystem = lib.mkForce false;
    ProtectKernelTunables = lib.mkForce false;
    ProtectControlGroups = lib.mkForce false;
  };


  services.open-webui = {
    enable = true;
    port = 8100;
    environment = {
      OFFLINE_MODE = "true";
      HF_HUB_OFFLINE = "1";
      ANALYTICS = "False";
    };
    package = pkgs.open-webui.overrideAttrs (old: {
      doCheck = false;
      propagatedBuildInputs = old.propagatedBuildInputs ++ (with pkgs.python3Packages; [requests tiktoken pyee]);
    });
  };

  services.comfyui = {
    enable = true;
    gpuSupport = "rocm";
    enableManager = true;
    port = 7860;
    dataDir = "/mnt/H/comfyui";
    extraArgs = [ "--disable-xformers" "--disable-pinned-memory" ];
    bundledCustomNodes = false;
  };



  # Configure Display Server (xserver seems to be an old name)
  services.xserver.xkb = {
    layout = "us";
  };

  # Enable multiple video drivers (automatically uses the correct one)
  services.xserver.videoDrivers = [
    # "amdgpu"
    "nvidia"
  ];

  # Enable zram
  services.zram-generator.enable = true;

  # Enable flatpaks and add declaratively
  services.flatpak = {
    enable = true;
    packages = [
      { appId = "com.usebottles.bottles//stable"; origin = "flathub";}
      { appId = "org.gnome.Platform//46"; origin = "flathub";}
      { appId = "moe.launcher.an-anime-game-launcher"; origin = "flathub";}
    ];
    remotes = [
    { name = "flathub"; location = "https://dl.flathub.org/repo/flathub.flatpakrepo"; }
    { name = "flathub-beta"; location = "https://dl.flathub.org/beta-repo/flathub-beta.flatpakrepo"; }
    ];
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };

  services.irqbalance.enable = true;
  services.tumbler.enable = true;
  services.gvfs.enable = true;


  services.mullvad-vpn = {
    package = pkgs.mullvad-vpn;
    enable = true;
    enableExcludeWrapper = true;
  };


  # Start input-remapper on startup with a delay
  systemd.services.input-remapper-sudo = {
    enable = true;
    wantedBy = ["default.target"];

    serviceConfig = {
      ExecStartPre = "${pkgs.unstable.coreutils-full}/bin/sleep 3";
      ExecStart = "${pkgs.unstable.sudo}/bin/sudo ${pkgs.unstable.input-remapper}/bin/input-remapper-service";
    };
  };

  systemd.services.systemd-vconsole-setup.unitConfig.After = "local-fs.target";

  systemd.services.game-index = {
    enable = true;
    wantedBy = ["default.target"];

    serviceConfig = {
      WorkingDirectory = "/home/rc/gameindex/";
      ExecStartPre = "${pkgs.unstable.coreutils-full}/bin/sleep 3";
      ExecStart = "${pkgs.bash}/bin/bash -c 'source .venv/bin/activate && python sync.py'";
    };
  };


  # XDG Portals
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
    ];
    config = {
      hyprland = {
        default = [ "hyprland" "gtk" ];
      };
    };
  };


  # Enable Zsh (config in home.nix)
  environment.pathsToLink = [ "/share/zsh" ];
  users.defaultUserShell = pkgs.unstable.zsh;
  programs.zsh.enable = true;


  # Enable dconf
  programs.dconf.enable = true;


  # Enable hyprland
  programs.hyprland.enable = true;
  programs.hyprland.portalPackage = pkgs.unstable.xdg-desktop-portal-hyprland;

  # Enable steam
  programs.steam = {
    enable = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    gamescopeSession.enable = true;
    extest.enable = true;
    protontricks.enable = true;
    protontricks.package = pkgs.unstable.protontricks;
    extraCompatPackages = [
      inputs.proton-cachyos.packages.${csystem}.default
    ];
    package = pkgs.unstable.steam.override {
      steam-unwrapped = pkgs.unstable.steam-unwrapped.overrideAttrs(final: prev: {
	postInstall = prev.postInstall + ''
	  sed -i 's|^Exec=steam |Exec=steam -console -nofriendsui |' $out/share/applications/steam.desktop
	'';
      });
    };
  };

  # Gamescope
  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  # Gamemode
  programs.gamemode = {
    enable = true;
    enableRenice = true;
  };

  # GPU Screen Recorder
  programs.gpu-screen-recorder = {
    enable = true;
    package = pkgs.master.gpu-screen-recorder;
  };

  # Git
  programs.git.enable = true;

  # htop (just in case btop doesn't work)
  programs.htop.enable = true;


  # nh for system cleaning
  programs.nh = {
    flake = "/home/flake";
    enable = true;
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep-since 5d --keep 5";
    };
  };

  programs.fzf.fuzzyCompletion = true;

  # Lazygit (Git TUI)
  programs.lazygit.enable = true;

  # Fixes unpatched packages
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
	zlib
	zstd
	stdenv.cc.cc.lib # provides libstdc++.so and libgcc_s.so
	curl
	openssl
	attr
	libssh
	bzip2
	libxml2
	acl
	libsodium
	util-linux
	xz
	systemd
	dbus # libdbus-1.so.3
	fontconfig # libfontconfig.so.1
	freetype # libfreetype.so.6
	glib # libglib-2.0.so.0
	libGL # libGL.so.1
	libxkbcommon # libxkbcommon.so.0
	libX11 # libX11.so.6
	wayland
      ];
  };

  # ssh auth
  programs.ssh.startAgent = true;


  # Enable executing appimages
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Use thunar file manager
  programs.thunar = {
    enable = true;
    plugins = with pkgs.unstable; [
      thunar-archive-plugin
      thunar-volman
      thunar-media-tags-plugin
    ];
  };

  programs.spicetify = {
    enable = true;
    enabledExtensions = with spicePkgs.extensions; [
      hidePodcasts
    ];
    theme = spicePkgs.themes.text;
    colorScheme = "TokyoNight";
  };





  # Xwayland
  programs.xwayland.enable = true;

  # Waydroid
  virtualisation.waydroid.enable = true;

  # 610 docker
  virtualisation.docker.enable = true;


  # Custom service
  services.fintracker = {
    enable = true;
    timezone = "America/New_York";
    environmentFile = "/var/lib/fintracker/fintracker.env";
    backup.directories = [
      "/mnt/D/fintracker-backups"
      "/mnt/G/fintracker-backups"
    ];
  };

  networking.hosts."100.102.213.14" = [ "nixos.tail65c93c.ts.net" ];

  systemd.services.tailscale-mullvad =
    let
      nft = "${pkgs.nftables}/bin/nft";
      rules = pkgs.writeText "tailscale-mullvad.nft" ''
        table inet tailscale_mullvad
        delete table inet tailscale_mullvad
        table inet tailscale_mullvad {
          # Mimic Mullvad's own split tunnel: excluded traffic carries ct mark
          # 0xf41 *and* fwmark 0x6d6f6c65. Must be a `route` chain so the kernel
          # re-routes the packet after the mark changes; setting only the ct mark
          # leaves it routed into wg0-mullvad, where it is dropped.
          # Priority -149 runs right after tailscaled's iptables mangle OUTPUT
          # rule (-150), which does CONNMARK --save-mark --nfmask 0xff0000 and
          # would otherwise copy 0x6d6f6c65's 0x6f0000 bits into the ct mark
          # (0xf41 -> 0x6f0f41), so Mullvad's accept/masquerade rules miss it.
          chain out {
            type route hook output priority -149; policy accept;
            # tailscaled's own sockets (control, DERP, WireGuard) use its bypass mark
            meta mark & 0x00ff0000 == 0x00080000 ct mark set 0x00000f41
            # tailnet peers (skip 100.64.0.0/24, where Mullvad's DNS lives)
            ip daddr 100.64.0.0/10 ip daddr != 100.64.0.0/24 ct mark set 0x00000f41
            ip6 daddr fd7a:115c:a1e0::/48 ct mark set 0x00000f41
            ct mark 0x00000f41 meta mark set 0x6d6f6c65
          }
          chain in {
            type filter hook input priority -151; policy accept;
            iifname "tailscale0" ct mark set 0x00000f41
          }
        }
      '';
    in
    {
      description = "Let Tailscale traffic bypass Mullvad";
      wantedBy = [ "multi-user.target" ];
      before = [ "tailscaled.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${nft} -f ${rules}";
        ExecStop = "${nft} delete table inet tailscale_mullvad";
      };
    };

  # Mullvad's content-blocking DNS lives in 100.64.0.0/26 (the last octet
  # encodes which blockers are on), which Tailscale's ts-input chain drops as
  # CGNAT traffic arriving outside tailscale0. tailscaled runs in iptables mode
  # and rebuilds ts-input whenever it reconfigures (login, network change,
  # restart), wiping our exception, so keep re-adding it instead of doing it once.
  systemd.services.tailscale-mullvad-dns =
    let
      iptables = "${pkgs.iptables}/bin/iptables";
      rule = "-i wg0-mullvad -s 100.64.0.0/26 -j ACCEPT";
    in
    {
      description = "Allow Mullvad DNS through Tailscale firewall";
      wantedBy = [ "multi-user.target" ];
      after = [ "tailscaled.service" "tailscale-mullvad.service" ];
      serviceConfig = {
        Restart = "always";
        RestartSec = 5;
        ExecStart = pkgs.writeShellScript "tailscale-mullvad-dns" ''
          while true; do
            if ${iptables} -w -n -L ts-input >/dev/null 2>&1 \
               && ! ${iptables} -w -C ts-input ${rule} 2>/dev/null; then
              ${iptables} -w -I ts-input 1 ${rule} && echo "Added Mullvad DNS exception to ts-input"
            fi
            sleep 5
          done
        '';
      };
    };


  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;

    settings = {
      providers."local-llama" = {
        name = "Local llama-server";
        base_url = "http://127.0.0.1:8200/v1";
        default_model = "Gemma4-26B-UC-Q4";
        discover_models = false;
        models."Gemma4-26B-UC-Q4".context_length = 262144;
        # Ask llama-server for at most one tool call per assistant turn.
        extra_body.parallel_tool_calls = false;
      };
      # Don't tell the model to batch independent tool calls into one turn.
      agent.parallel_tool_call_guidance = false;
      model = {
        default = "Gemma4-26B-UC-Q4";
        provider = "custom:local-llama";
        base_url = "http://127.0.0.1:8200/v1";
        context_length = 262144;
      };
      model_catalog.excluded_providers = [ "nous" "anthropic" ];

      # Image generation through the local ComfyUI server (services.comfyui, port 7860),
      # using the workflow + plugin installed by hermesHomeFiles below.
      plugins.enabled = [ "image_gen/comfyui" ];
      image_gen = {
        provider = "comfyui";
        comfyui = {
          host = "http://127.0.0.1:7860";
          workflow = "Flux2-Klein-GGUF.json"; # relative to HERMES_HOME
          timeout = 600;
        };
      };

      # Hermes' default deferred-tool list minus "image_generate", so the image tool is
      # always loaded instead of hidden behind tool search. This list REPLACES the default,
      # so tools Hermes adds to its default in future versions won't be deferred here.
      tools.tool_search.defer = [
        "computer_use" "session_search" "todo_list" "process_manage" "cronjob_manage"
        "browser_vault" "text_to_speech" "manage_connections"
        "drive_preview" "gui_tour" "desktop_preview" "annotate_preview" "manage_catalog"
        "show_tip" "desktop_project" "close_terminal"
        "set_theme" "read_terminal" "read_window_below" "focus_pane"
      ];
    };

    # Copied (not symlinked) into /var/lib/hermes/.hermes on each activation.
    hermesHomeFiles = {
      "plugins/image_gen/comfyui/plugin.yaml" = ./hermes/comfyui/plugin.yaml;
      "plugins/image_gen/comfyui/__init__.py" = ./hermes/comfyui/__init__.py;
      "Flux2-Klein-GGUF.json" = ./hermes/Flux2-Klein-GGUF.json;
    };
  };

  services.hermes-webui = {
    enable = true;
    host = "127.0.0.1";
    port = 8787;
    stateDir = "/var/lib/hermes-webui";
    user = "hermes";
    group = "hermes";
    hermesHome = "/var/lib/hermes/.hermes";
    agent.package = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };



  # Firewall for NFS
  networking.firewall.allowedTCPPorts = [ 111 2049 4000 4001 4002 20048 ];
  networking.firewall.allowedUDPPorts = [ 111 2049 4000 4001 4002 20048 ];


  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?

}
