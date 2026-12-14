# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  hostname,
  pkgs,
  lib,
  modulesPath,
  ...
}:

{

  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    ../config-commons.nix
    ../../nixos/gnome
    ../../nixos/syncthing.nix
    ../../nixos/smb-cache.nix
    ../../nixos/vr
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "thunderbolt"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [
    "amdgpu"
    "thunderbolt"
  ];
  boot.kernelModules = [
    "kvm-amd"
    "v4l2loopback"
  ];

  programs.nh.flake = "/home/llelievr/dotfiles#laptop";

  services.hardware.bolt.enable = true;

  # eGPU (RX 7900 XTX via TB4 dock) already binds to amdgpu automatically.
  # This flag rebuilds Blender with HIP so Cycles can use it.
  nixpkgs.config.rocmSupport = true;

  boot.extraModulePackages = with config.boot.kernelPackages; [
    v4l2loopback
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/cdf89972-05d7-4462-a336-36fecc37e946";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/1597-E473";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  swapDevices = [
    { device = "/dev/disk/by-uuid/f140a6df-ded2-4cdd-ab81-88c290bedf14"; }
  ];

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.eth0.useDHCP = lib.mkDefault true;
  # networking.interfaces.wlp1s0.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.thermald.enable = false;

  security.pam.services.sudo.fprintAuth = true;
  security.pam.services.polkit-1.fprintAuth = true;

  hardware.enableRedistributableFirmware = true;

  boot.kernelParams = [
    # NuPhy keyboard + USB audio: ignore power requirements; Framework 16 keyboard+touchpad: no autosuspend
    "usbcore.quirks=19f5:32f5:bk,0d8c:0102:bk,32ac:0012:bk,32ac:0014:bk"
    "usbcore.autosuspend=-1"
  ];

  boot.extraModprobeConfig = ''
    # Quirk for UGREEN dock - ignore power requirements
    options usbcore quirks=3188:5335:k

    options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1

  '';

  # If you want to keep udev rules, use this modernized version 
  # that targets the specific problematic hub chip (Fresco Logic)
  services.udev.extraRules = ''
    # Disable autosuspend for the internal Fresco Logic Hub
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="1d5c", ATTR{idProduct}=="5801", TEST=="power/control", ATTR{power/control}="on"

    # Disable autosuspend for the Ugreen Dock controller itself
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="3188", ATTR{idProduct}=="5335", TEST=="power/control", ATTR{power/control}="on"

    # Framework 16 Input Cover: keyboard (0012) and numpad (0014) — prevent random disconnect on power transitions
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="32ac", ATTR{idProduct}=="0012", TEST=="power/control", ATTR{power/control}="on"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="32ac", ATTR{idProduct}=="0014", TEST=="power/control", ATTR{power/control}="on"

    # Samsung 990 Pro (144d:a80c): keep PCIe link powered — D3cold resume causes 10s timeout and I/O errors
    ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x144d", ATTR{device}=="0xa80c", ATTR{power/control}="on"
  '';

  boot.loader.grub.configurationLimit = 20;

  networking.firewall.enable = false;
  networking.enableIPv6 = false;
}
