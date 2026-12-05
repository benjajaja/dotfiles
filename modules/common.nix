# Common NixOS configuration shared across all machines
{ config, pkgs, pkgs-unstable, lib, inputs, claude-code, ... }:

let
  git-recent = pkgs.callPackage ../packages/git-recent.nix {};
  trenchbroom = pkgs.callPackage ../packages/trenchbroom.nix {};

  # Directories under ./fonts containing .ttf files; add a name here to install a font.
  localFonts = [
    "spectral"
    "Zen_Old_Mincho"
    "BioRhyme_Expanded"
    "Flamenco"
    "Graduate"
    "Stint_Ultra_Expanded"
    "manufacturing-consent"
  ];
  mkLocalFont = dir: pkgs.runCommand "${dir}-fonts" {} ''
    mkdir -p $out/share/fonts/truetype
    cp ${./fonts + "/${dir}"}/*.ttf $out/share/fonts/truetype/
  '';
in
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.auto-optimise-store = true;
  nix.settings.trusted-users = ["root" "@wheel"];
  nix.distributedBuilds = true;
  nix.buildMachines = [
    { hostName = "eu.nixbuild.net";
      systems = [ "aarch64-linux" "riscv64-linux" "x86_64-darwin" "aarch64-darwin" ];
      maxJobs = 100;
      supportedFeatures = [ "benchmark" "big-parallel" ];
    }
  ];

  # Bootloader
  boot.loader.systemd-boot = {
    enable = true;
    consoleMode = "keep";
    configurationLimit = 15;
    memtest86.enable = true;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  boot.plymouth.enable = true;
  boot.supportedFilesystems = [ "ntfs" ];
  boot.blacklistedKernelModules = [ "dvb_usb_rtl28xxu" "rtl2832" "rtl2830" ]; # tinkering

  # A DBus service that allows applications to update firmware
  services.fwupd.enable = true;

  # Enable networking
  networking.networkmanager.enable = true;
  networking.networkmanager.plugins = with pkgs; [ networkmanager-openvpn ];

  networking.wg-quick.interfaces = {
    wg0 = {
      address = [ "10.0.50.3/32" ];
      privateKeyFile = "/etc/wireguard/laptop.key";
      dns = [ "192.168.8.1" ];
      autostart = false;

      peers = [
        {
          publicKey = "rBuslEAt+tKDXIaqu/wOQQLewhVVWSe8AMFL1iVwNHU=";
          allowedIPs = [
            "10.0.50.0/24"
            "192.168.8.0/24"
          ];
          endpoint = "qdice.wtf:51820";
          persistentKeepalive = 25;
        }
      ];
    };
  };

  # Set your time zone
  time.timeZone = "Atlantic/Canary";

  # Select internationalisation properties
  i18n.defaultLocale = "en_US.UTF-8";

  services.dbus = {
    enable = true;
    packages = [ pkgs.dconf ];
  };

  # Niri module handles portals (gnome + gtk) and gnome-keyring automatically
  programs.niri.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.swaylock.text = ''
    auth include greetd
  '';
  security.pam.loginLimits = [
    # { domain = "@users"; item = "rtprio"; type = "-"; value = 1; }
    { domain = "@audio"; type = "hard"; item = "rtprio"; value = 95; }
    { domain = "@audio"; type = "soft"; item = "rtprio"; value = 95; }
    { domain = "@audio"; type = "hard"; item = "memlock"; value = "unlimited"; }
    { domain = "@audio"; type = "soft"; item = "memlock"; value = "unlimited"; }
  ];
  security.polkit.enable = true;
  services.upower.enable = true;
  services.gvfs.enable = true;

  # Enable CUPS to print documents
  services.printing.enable = true;
  services.autorandr.enable = false;

  hardware.bluetooth.enable = true;
  hardware.keyboard.qmk.enable = true;

  # Define a user account
  users.users.gipsy = {
    isNormalUser = true;
    description = "gipsy";
    shell = pkgs.fish;
    extraGroups = [ "networkmanager" "wheel" "docker" "disk" "audio" "video" "adbusers" "kvm" "dialout" "plugdev"];
  };

  programs.fish.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "olm-3.2.16"
  ];
  nixpkgs.config.packageOverrides = pkgs: {
    steam = pkgs.steam.override {
      extraPkgs = pkgs: with pkgs; [
        libgdiplus
      ];
    };
  };
  nixpkgs.config.problems.handlers = {
    paste.broken = "warn"; # or "ignore"
  };

  security.sudo.enable = true;
  security.sudo.wheelNeedsPassword = false;

  virtualisation.docker.enable = true;

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "ignore";
  };

  environment.systemPackages = with pkgs; [
    nano # leave this as last resort editor!
    swaybg
    starship
    busybox
    fish

    xwayland-satellite
    wdisplays
    fuzzel
    wget
    git
    killall
    nixos-option
    stow
    mesa-demos # glxinfo
    inxi
    xdpyinfo
    pciutils
    ethtool
    usbutils
    traceroute
    inetutils
    iperf
    unrar
    nfs-utils
    imv
    swayimg
    oculante
    loupe
    wireguard-tools
    dig

    inputplug
    firefox
    pkgs-unstable.ladybird
    dmenu
    thunar
    thunar-archive-plugin
    nautilus
    adwaita-icon-theme
    gimp
    tuigreet
    yazi
    ranger

    gnumake
    gcc
    ssm-session-manager-plugin
    vcprompt

    (steam.override {
       extraPkgs = pkgs: [ mesa-demos ];
    }).run
    steamcmd
    wine64

    htop
    btop
    docker-compose

    # wm session
    hsetroot
    networkmanagerapplet
    pasystray
    pavucontrol
    pulseaudio
    pulsemixer
    gvfs
    samba
    rubik
    cbatticon
    flameshot
    swappy
    grim
    slurp
    xfce4-clipman-plugin
    mate-applets
    brightnessctl
    obs-studio
    obs-cmd
    emote
    swayidle
    swaylock-effects
    wl-clipboard
    gnome-calculator
    readability-cli
    pandoc
    python313Packages.markdownify
    python313Packages.html2text

    # terminals
    kitty
    xterm
    contour
    wezterm
    kdePackages.konsole
    ghostty
    enlightenment.terminology
    warp-terminal
    rio
    mlterm
    blackbox-terminal
    xfce4-terminal

    # programs
    tmux
    qutebrowser
    neovide
    tig
    gitui
    delta
    chromium
    libreoffice
    inkscape
    nheko
    kdePackages.neochat
    fractal
    mumble
    iamb
    dino

    mdfried
    glow
    ncdu
    gnupg
    awscli
    file
    exiftool
    _1password-cli
    jq
    postgresql
    dbeaver-bin
    eza
    parquet-tools
    zed-editor
    transmission_4-gtk
    transmission-remote-gtk
    celluloid
    vscode
    devenv
    gh
    niv
    nodejs
    ffmpeg
    mpv
    losslesscut-bin
    watchexec
    gmetronome
    klick
    jack2
    pipewire.jack
    vital
    ardour
    aubio
    sox
    audacity
    sonic-visualiser
    vamp-plugin-sdk
    musescore
    kdePackages.kdenlive
    shotcut

    # work dev
    go
    gopls
    delve
    terraform
    git-recent
    python313
    google-cloud-sdk
    nil
    ruff

    # hobby dev
    rustc
    cargo
    cargo-deny
    cargo-watch
    rust-analyzer
    clippy
    rustfmt
    cargo-watch
    cargo-readme
    cargo-make
    cargo-fuzz
    cmake
    pkg-config
    elmPackages.elm-language-server
    elmPackages.elm-test
    elmPackages.elm-format
    pyright

    bat
    tree-sitter

    ripgrep
    sd
    fd
    fzf
    fastfetch

    unzip
    zip
    unar
    exfatprogs

    # debug / unusual
    mesa-demos # glxinfo
    vulkan-tools
    xev
    xrdb
    imagemagick
    binutils
    xwd

    # tinkering
    arduino
    arduino-cli
    gqrx
    rtl_433
    rtl-sdr
    rtl-ais
    sdrpp
    (pkgs.python3.withPackages (ps: with ps; [
      esptool
      pyserial
    ]))

    trenchbroom
    blender
    icu
    prismlauncher
    pkgs-unstable.openttd
    pkgs-unstable.python313Packages.meshtastic
    # claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs-unstable.claude-code
    opencode
    qwen-code
    mistralclient
    mistral-rs
    uv
    nixpkgs-review
    linuxConsoleTools
  ];

  services.udev.extraRules = ''
    # CP210x (Silicon Labs) UART
    SUBSYSTEM=="tty", ATTRS{idVendor}=="10c4", ATTRS{idProduct}=="ea60", GROUP="dialout", MODE="0666"

    # CH340 chips
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", GROUP="dialout", MODE="0666"
  '';
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "esc";
        esc = "capslock";
      };
    };
  };

  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber.enable = true;
  };
  security.rtkit.enable = true;

  services.libinput = {
      enable = true;
      touchpad = {
        disableWhileTyping = true;
        tapping = false;
        clickMethod = "buttonareas";
      };
  };

  services.displayManager = {
    defaultSession = "niri";
  };

  console.useXkbConfig = true;

  environment.variables = {
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
  };

  fonts.packages = with pkgs; [
    corefonts
    fira-code
    fira-mono
    nerd-fonts.agave
    nerd-fonts.droid-sans-mono
    nerd-fonts.envy-code-r
    nerd-fonts.fira-code
    nerd-fonts.hurmit
    nerd-fonts.iosevka-term
    # nerd-fonts.jetbrains-mono
    nerd-fonts.monofur
    nerd-fonts.profont
    nerd-fonts.mononoki
    nerd-fonts.shure-tech-mono
    nerd-fonts.terminess-ttf
    nerd-fonts.ubuntu-mono
    profont
    termsyn
    tamsyn
    tamzen
    noto-fonts
    noto-fonts-cjk-sans
    unifont
    dejavu_fonts
    symbola
  ] ++ map mkLocalFont localFonts;

  programs = {
    bash = {
      shellAliases = {
        nv = "nvim";
      };
      interactiveShellInit = ''
        eval "$(starship init bash)"
        set -o vi
        set show-mode-in-prompt on
        set vi-cmd-mode-string "\1\e[2 q\2"
        set vi-ins-mode-string "\1\e[6 q\2"
      '';
    };
    dconf.enable = true;
    direnv = {
      enable = true;
      nix-direnv.enable = true;
      silent = true;
    };
    neovim = {
      enable = true;
      package = pkgs.neovim-unwrapped;
      defaultEditor = true;
      configure.packages.neovimPlugins = with pkgs.vimPlugins; {
        start = [ vim-nix barbar-nvim vim-repeat vim-surround nerdcommenter ];
      };
      configure.customRC = ''
        syntax enable
        set softtabstop=2
        set tabstop=2
        set shiftwidth=2
        set expandtab
        nnoremap <silent>    <C-PageUp> :BufferPrevious<CR>
        nnoremap <silent>    <C-PageDown> :BufferNext<CR>
        nnoremap <silent>    <C-K> :BufferPrevious<CR>
        nnoremap <silent>    <C-J> :BufferNext<CR>
        nnoremap <silent>    <C-H> :BufferMovePrevious<CR>
        nnoremap <silent>    <C-L> :BufferMoveNext<CR>
        nnoremap <silent>    <C-W> :BufferClose<CR>
      '';
    };
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      gamescopeSession.enable = true;
    };
    ssh = {
      startAgent = false;
      extraConfig = ''
        # GitHub: dedicated key + hybrid post-quantum key exchange (mlkem768x25519).
        # Old ~/.ssh/id_ed25519 stays registered on GitHub as fallback; to roll back,
        # remove this block.
        Host github.com
            KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512
            IdentityFile /home/gipsy/.ssh/id_ecdsa_github
            IdentitiesOnly yes

        # Home devices
        Host ops
            IdentityFile /home/gipsy/.ssh/id_ed25519_home
            IdentitiesOnly yes

        Host router 192.168.8.1
            HostName 192.168.8.1
            User root
            IdentityFile /home/gipsy/.ssh/id_ed25519_home
            IdentitiesOnly yes

        Host eu.nixbuild.net
        PubkeyAcceptedKeyTypes ssh-ed25519
        ServerAliveInterval 60
        IdentityFile /home/gipsy/.ssh/id_ed25519
      '';
      knownHosts = {
        nixbuild = {
          hostNames = [ "eu.nixbuild.net" ];
          publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPIQCZc54poJ8vqawd8TraNryQeJnvH1eLpIDgbiqymM";
        };
      };
    };
    seahorse.enable = true;
  };

  qt.platformTheme = "qt5ct";

  services.blueman.enable = true;

  services.udev.packages = with pkgs; [ qmk-udev-rules rtl-sdr limesuite ];

  services.power-profiles-daemon.enable = false;
  services.auto-cpufreq.enable = true;
  services.auto-cpufreq.settings = {
    battery = {
       governor = "powersave";
       turbo = "never";
    };
    charger = {
       governor = "performance";
       turbo = "auto";
    };
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  networking.firewall.allowedUDPPorts = [
    24727 # AusweisApp
  ];

  programs = {
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc.lib
        zlib
      ];
    };
  };

  services.greetd = {
    enable = true;
    settings = rec {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet -t -r --remember-session --asterisks -s \"/etc/tuigreeter/sessions\"";
      };
    };
  };

  systemd.services.greetd.serviceConfig = {
    Type = "idle";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal";
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };

  environment.etc."tuigreeter/sessions/niri".text = ''
    [Desktop Entry]
    Name=Niri
    Exec="${pkgs.niri}/bin/niri-session"
    '';
  environment.etc."tuigreeter/sessions/bash".text = ''
    [Desktop Entry]
    Name=bash
    Exec="${pkgs.bash}/bin/bash"
    '';

  services.udisks2.enable = true;

  # Enable NFS client support
  services.rpcbind.enable = true;

  # Define the NFS mount
  fileSystems."/mnt/ops" = {
    device = "ops:/srv";
    fsType = "nfs4";
    options = [
      "nfsvers=4"
      "nofail"
      "_netdev"
      "timeo=5"
      "retrans=2"
      "hard"
    ];
  };

  systemd.services.backup-sync = {
    description = "Sync Pictures and Documents to NFS";
    script = ''
      ${pkgs.rsync}/bin/rsync -rt /home/gipsy/Pictures/ /mnt/ops/backup/Pictures/
      ${pkgs.rsync}/bin/rsync -rt /home/gipsy/Documents/ /mnt/ops/backup/Documents/
      ${pkgs.rsync}/bin/rsync -rt /home/gipsy/Music/ /mnt/ops/backup/Music/
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "gipsy";
    };
  };

  systemd.timers.backup-sync = {
    description = "Run backup sync daily";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  xdg.mime.defaultApplications = {
    "inode/directory" = "org.gnome.Nautilus.desktop";
    "image/jpeg" = "imv.desktop";
    "image/png" = "imv.desktop";
    "image/gif" = "imv.desktop";
    "image/webp" = "imv.desktop";
    "image/svg+xml" = "imv.desktop";
    "image/x-icon" = "imv.desktop";
    "image/vnd.microsoft.icon" = "imv.desktop";
    "image/bmp" = "imv.desktop";
    "image/tiff" = "imv.desktop";
    "image/x-tiff" = "imv.desktop";
    "image/x-canon-cr2" = "imv.desktop";
    "image/x-canon-crw" = "imv.desktop";
    "image/x-nikon-nef" = "imv.desktop";
    "image/x-sony-arw" = "imv.desktop";
    "image/x-pixmap" = "imv.desktop";
    "image/x-portable-pixmap" = "imv.desktop";
    "image/x-portable-graymap" = "imv.desktop";
    "image/x-portable-bitmap" = "imv.desktop";
  };

  system.stateVersion = "22.05";
}
