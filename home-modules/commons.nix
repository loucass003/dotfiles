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

  ltrace-nocheck = pkgs.ltrace.overrideAttrs (old: { doCheck = false; });

  kicad-mcp = pkgs.runCommand "kicad-mcp" { buildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir -p $out/bin
    makeWrapper ${inputs.kicad-mcp.packages.${pkgs.system}.default}/bin/kicad-mcp \
      $out/bin/kicad-mcp \
      --prefix PATH : ${pkgs.kicad}/bin
  '';

  # Every pad click froze KiCad ~1 s per redraw: cross-probing repaints the GL
  # canvas of an editor hidden behind the other one, mutter sends no frame
  # callbacks for hidden surfaces, and Xwayland holds the vsynced swap on its
  # 1000 ms fallback timer. vblank_mode=0 makes Mesa refuse the swap interval
  # KiCad asks for, so swaps never wait.
  kicad-novsync = pkgs.symlinkJoin {
    name = "kicad-novsync";
    paths = [ pkgs.kicad ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in kicad pcbnew eeschema gerbview pl_editor pcb_calculator bitmap2component; do
        wrapProgram $out/bin/$bin --set vblank_mode 0
      done
    '';
  };

  kicad-mcp-config = builtins.toJSON {
    mcpServers.kicad.command = "${kicad-mcp}/bin/kicad-mcp";
  };

  intellij-idea = (inputs.sapphiree.overlays.default pkgs pkgs).intellij-idea;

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
    ltrace-nocheck # library call monitoring (checks disabled, sandbox-incompatible testsuite)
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
    kicad-novsync
    inputs.solidcraft.packages.${pkgs.system}.default
    gamescope
    mangohud
    vulkan-tools
    bambu-studio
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

    (forceXToolkit intellij-idea "intellij-idea")
    (forceXToolkit jetbrains.datagrip "datagrip")
    slimevr

    # Unity for VRChat worlds
    unityhub
    inputs.unity-cli.packages.${pkgs.system}.default

    kdePackages.kdenlive

    rpi-imager

    proton-vpn
    gimp
    vlc
    mixxx
    steam-run
    obsidian

    discord-wl

    inputs.figma-desktop.packages.${pkgs.system}.figma-desktop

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

    # Claude Code on the local LM Studio server, with only the KiCad MCP loaded.
    # Pass the LM Studio model id: claude-local --model <id>
    (pkgs.runCommand "claude-local" { buildInputs = [ pkgs.makeWrapper ]; } ''
      mkdir -p $out/bin
      makeWrapper ${inputs.claude-code.packages.${pkgs.system}.claude-code}/bin/claude \
        $out/bin/claude-local \
        --prefix PATH : ${pkgs.nodejs}/bin \
        --add-flags "--bare --strict-mcp-config --permission-mode default" \
        --add-flags "--mcp-config ${pkgs.writeText "kicad-mcp.json" kicad-mcp-config}" \
        --set ANTHROPIC_BASE_URL "http://localhost:1234" \
        --set ANTHROPIC_API_KEY "lmstudio" \
        --set CLAUDE_CODE_MAX_CONTEXT_TOKENS "64000" \
        --set CLAUDE_CODE_MAX_OUTPUT_TOKENS "8000" \
        --set MAX_THINKING_TOKENS "0"
    '')

    inputs.llm-agents.packages.${pkgs.system}.claude-desktop

    inputs.lmstudio.packages.${pkgs.system}.lmstudio
    # inputs.graphify.packages.${pkgs.system}.default

    ventoy
  ];

  home.file.".lmstudio/mcp.json".text = kicad-mcp-config;

  xdg.configFile."kicad/10.0/colors/witchhazel.json".source = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/theacodes/witchhazel/e297207c4cf196d4049a1e7920a24a1b8e6a0541/kicad/colors/witchhazel.json";
    hash = "sha256-sWxK2uzpvnlvMI1ROKCu4ld+lldM+Xz4OIOoRybqtU8=";
  };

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

  programs.vivaldi = {
    enable = true;
    commandLineArgs = [
      "--enable-features=UseOzonePlatform"
      "--ozone-platform=wayland"
      "--disable-features=PasswordManager"
    ];
    extensions = [
      { id = "ghmbeldphafepmbegfdlkpapadhbakde"; }
    ];
  };
}
