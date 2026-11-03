# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  hostname,
  pkgs,
  ...
}:

{
  imports = [
  ];

  # sops-nix: use each machine's SSH host key for runtime secret decryption.
  # Your personal age key (from .sops.yaml) is used when editing secrets.
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

  # API key for the self-hosted omniroute gateway (used by `claude-omni`).
  # Decrypted to /run/secrets/omniroute/api_key at activation.
  sops.secrets."omniroute/api_key" = {
    sopsFile = ../secrets/omniroute.yaml;
    owner = "llelievr";
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nix.settings = {
    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://claude-code.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="
    ];
  };

  nix.optimise.automatic = true;

  programs.nh = {
    enable = true;
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep 5 --keep-since 30d";
    };
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.supportedFilesystems = [ "ntfs" ];
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
    };
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      default = "saved";
    };
  };

  networking = {
    hostName = hostname;
    networkmanager.enable = true;
  };

  time.timeZone = "Europe/Amsterdam";
  i18n.defaultLocale = "en_US.UTF-8";

  programs.xwayland.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;

  security = {
    rtkit.enable = true;
    polkit.enable = true;
  };
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;

    # Unified Configuration for Pipewire Daemons
    extraConfig = {
      # Global Pipewire Audio Server Properties & Your Custom Loopback
      pipewire = {
        "99-balanced" = {
          "context.properties" = {
            "default.clock.rate" = 48000;
            "default.clock.quantum" = 768;
            "default.clock.min-quantum" = 512;
            "default.clock.max-quantum" = 1536;
          };
        };
        "99-my-lfe-loopback" = {
          "context.modules" = [
            {
              name = "libpipewire-module-loopback";
              args = {
                "audio.position" = [
                  "FL"
                  "FR"
                ];
                "capture.props" = {
                  "media.class" = "Audio/Sink";
                  "node.name" = "myloop";
                  "node.description" = "MyLoop";
                };
                "playback.props" = {
                  "node.name" = "myloop_playback";
                  "node.description" = "MyLoop_Playback";
                  "node.target" = "alsa_output.usb-0d8c_USB_Sound_Device-00.analog-surround-51";

                  # Target the exact hardware pins for a 4-channel front/rear map
                  "audio.position" = [
                    "FL"
                    "FR"
                    "RL"
                    "RR"
                  ];
                  "audio.rate" = 48000;

                  # Simple method forces a raw front-to-rear channel mirror bypass
                  "channelmix.normalize" = false;
                  "channelmix.upmix" = true;
                  "channelmix.upmix-method" = "simple";
                };
              };
            }
          ];
        };
      };

      # Native PulseAudio Compatibility Server Configuration
      pipewire-pulse = {
        "99-pulse" = {
          "pulse.properties" = {
            "flat-volumes" = false;
          };
        };
      };
    };

    # Unified Configuration for the WirePlumber Session Manager
    wireplumber = {
      enable = true;

      # Setting up custom runtime tweaks
      extraConfig = {
        "10-bluetooth" = {
          "wireplumber.settings" = {
            "bluetooth.autoswitch-to-headset-profile" = false;
          };
          "monitor.bluez.rules" = [
            {
              matches = [ { "device.name" = "bluez_card.C8_7B_23_59_F4_75"; } ];
              actions = {
                update-props = {
                  "bluez5.auto-connect" = [ "a2dp_sink" ];
                  "device.profile" = "a2dp-sink";
                };
              };
            }
          ];
        };
      };

      # Forcing Alsa properties over the nix store derivation layer
      configPackages = [
        (pkgs.writeTextDir "share/wireplumber/wireplumber.conf.d/51-force-surround.conf" ''
          monitor.alsa.rules = [
            {
              matches = [
                {
                  "device.name" = "alsa_card.usb-0d8c_USB_Sound_Device-00"
                }
              ]
              actions = {
                update-props = {
                  "device.profile" = "output:analog-surround-41+input:analog-stereo"
                }
              }
            }
          ]
        '')
      ];
    };
  };

  virtualisation = {
    docker = {
      enable = true;
      autoPrune.enable = true;
      logDriver = "json-file";
      extraOptions = "--log-opt max-size=10m --log-opt max-file=3";
    };
  };

  programs = {
    zsh.enable = true;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    nrfconnect
    segger-jlink-headless
  ];

  fonts.enableDefaultPackages = true;
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  environment.shells = with pkgs; [
    zsh
  ];

  hardware.bluetooth = {
    enable = true; # enables support for Bluetooth
    powerOnBoot = true; # powers up the default Bluetooth controller on boot
    settings = {
      General = {
        Privacy = "device";
        JustWorksRepairing = "always";
        Class = "0x000100";
        FastConnectable = "true";
      };
    };
  };
  hardware.xpadneo.enable = true;
  services.blueman.enable = true;
  services.teamviewer.enable = true;

  services.xserver = {
    enable = true;
    videoDrivers = [ "amdgpu" ];
    xkb = {
      layout = "us";
      variant = "";
    };
  };

  users.users.llelievr = {
    isNormalUser = true;
    description = "llelievr";
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "docker"
      "dialout"
      "kvm"
      "adbusers"
    ];
    shell = pkgs.zsh;
  };

  services.udev.packages = [
    pkgs.slimevr
    pkgs.nrf-udev
    pkgs.segger-jlink-headless
  ];

  # Disable autologin to avoid session conflicts
  services.displayManager.autoLogin.enable = false;
  services.getty.autologinUser = null;
  services.tailscale.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?

  hardware.graphics.extraPackages = with pkgs; [
    rocmPackages.clr.icd
  ];
}
