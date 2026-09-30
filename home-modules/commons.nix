{
  config,
  inputs,
  pkgs,
  pkgs-stable,
  ...
}:

let
  enableWayland =
    drv: bin:
    drv.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
      postFixup = (old.postFixup or "") + ''
        wrapProgram $out/bin/${bin} \
          --add-flags "--enable-features=UseOzonePlatform,WaylandWindowDecorations,WaylandPerMonitorScaling" \
          --add-flags "--ozone-platform=wayland"
      '';
    });

  discord-wl = enableWayland pkgs.discord "discord";
  spotify-wl = enableWayland pkgs.spotify "spotify";

  # JBR's Wayland toolkit spawns popups at wrong positions when the main window
  # sits on a monitor right of the origin. Broken since jetbrains.jdk
  # 25.0.2-b432.48; still unfixed upstream (JBR-10424, nixpkgs#530364).
  # Pin these IDEs to XWayland until it lands.
  #
  # Wrapped from outside rather than via the builder's extraWrapperArgs: that arg
  # is in excludeDrvArgNames, so overrideAttrs never reaches extendDrvArgs and the
  # flag would silently vanish.
  forceXToolkit =
    drv: bin:
    pkgs.symlinkJoin {
      name = "${drv.pname}-xtoolkit";
      paths = [ drv ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      # XToolkit ignores Xft.dpi, so it renders 1:1 into Xwayland's 2x coordinate
      # space and mutter halves it. uiScale=2 matches xwayland-scaling-factor,
      # which mutter then downsamples to each monitor's scale.
      postBuild = ''
        wrapProgram $out/bin/${bin} \
          --add-flags "-Dawt.toolkit.name=XToolkit" \
          --add-flags "-Dsun.java2d.uiScale.enabled=true" \
          --add-flags "-Dsun.java2d.uiScale=2"
      '';
      inherit (drv) meta;
    };
in
{

  # Packages that should be installed to the user profile.
  home.packages = with pkgs; [
    oh-my-zsh
    nerd-fonts.fira-code
    source-han-sans

    # archives
    zip
    xz
    unzip
    p7zip

    # utils
    jq # A lightweight and flexible command-line JSON processor
    rclone # Sync tool for cloud storage

    # networking tools
    mtr # A network diagnostic tool
    iperf3
    dnsutils # `dig` + `nslookup`
    ldns # replacement of `dig`, it provide the command `drill`
    socat # replacement of openbsd-netcat
    nmap # A utility for network discovery and security auditing
    ipcalc # it is a calculator for the IPv4/v6 addresses

    # nix related
    nix-output-monitor
    nixfmt

    # secrets management
    sops
    age
    ssh-to-age

    htop
    btop # replacement of htop/nmon
    iotop # io monitoring
    iftop # network monitoring

    # system call monitoring
    strace # system call monitoring
    ltrace # library call monitoring
    lsof # list open files

    # system tools
    sysstat
    lm_sensors # for `sensors` command
    ethtool
    pciutils # lspci
    usbutils # lsusb
    gparted

    wireplumber

    easyeffects
    pwvucontrol
    crosspipe
    roomeqwizard
    alsa-utils
    ledfx

    orca-slicer
    sidequest
    gamescope
    mangohud
    vulkan-tools
    # bambu-studio
    parsec-bin
    blender
    (plex-desktop.override {
      extraEnv = {
        QT_STYLE_OVERRIDE = "default";
      };
    })
    spotify-wl
    (
      (prismlauncher.override {
        additionalPrograms = [
          ffmpeg
          glfw3-minecraft
          zenity
          xkeyboard_config
        ];
        jdks = [
          temurin-bin-17
          temurin-bin-21
        ];
      })
    )

    proton-pass

    (forceXToolkit jetbrains.idea "idea")
    (forceXToolkit jetbrains.datagrip "datagrip")
    slimevr

    kdePackages.kdenlive

    rpi-imager

    proton-vpn
    gimp
    vlc
    mixxx
    steam-run
    obsidian

    discord-wl

    android-studio
    android-tools

    (pkgs.runCommand "claude-code-wrapped" { buildInputs = [ pkgs.makeWrapper ]; } ''
      mkdir -p $out/bin
      makeWrapper ${inputs.claude-code.packages.${pkgs.system}.claude-code}/bin/claude \
        $out/bin/claude \
        --prefix PATH : ${pkgs.nodejs}/bin
    '')

    (pkgs.runCommand "claude-omni" { buildInputs = [ pkgs.makeWrapper ]; } ''
      mkdir -p $out/bin
      makeWrapper ${inputs.claude-code.packages.${pkgs.system}.claude-code}/bin/claude \
        $out/bin/claude-omni \
        --prefix PATH : ${pkgs.nodejs}/bin \
        --add-flags "--model opusplan" \
        --run 'export ANTHROPIC_AUTH_TOKEN="$(cat /run/secrets/omniroute/api_key)"' \
        --set ANTHROPIC_BASE_URL "http://100.85.76.26:20128" \
        --set ANTHROPIC_DEFAULT_OPUS_MODEL "planning" \
        --set ANTHROPIC_DEFAULT_SONNET_MODEL "executing" \
        --set ANTHROPIC_DEFAULT_HAIKU_MODEL "executing"
    '')

    codex
    # inputs.lmstudio.packages.${pkgs.system}.lmstudio
    # inputs.graphify.packages.${pkgs.system}.default
  ];

  xdg.configFile."autostart/spotify.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Spotify
    Exec=${spotify-wl}/bin/spotify
    X-GNOME-Autostart-enabled=true
  '';

  xdg.configFile."autostart/discord.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Discord
    Exec=${discord-wl}/bin/discord
    X-GNOME-Autostart-enabled=true
  '';

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs-stable.obs-studio-plugins; [
    ];
  };

  # basic configuration of git, please change to your own
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user.name = "loucass003";
      user.email = "loucass003@gmail.com";
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
    };
  };

  programs.gh.enable = true;

  programs.vscode = {
    enable = true;
  };

  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      sansSerif = [
        "Noto Sans"
        "Noto Sans CJK JP"
      ];
      serif = [
        "Noto Serif"
        "Noto Serif CJK JP"
      ];
      monospace = [
        "FiraCode Nerd Font"
        "Noto Sans CJK JP"
      ];
      emoji = [ "Noto Color Emoji" ];
    };
  };

  programs.brave = {
    enable = true;
    package = pkgs.brave;
    commandLineArgs = [
      "--enable-features=UseOzonePlatform"
      "--ozone-platform=wayland"
      "--disable-features=PasswordManager"
    ];
    extensions = [
      { id = "ghmbeldphafepmbegfdlkpapadhbakde"; }
      { id = "eimadpbcbfnmbkopoojfekhnkhdbieeh"; }
    ];
  };
}
