# VR stack for the Quest 3: WiVRn streams to the headset and is the OpenXR
# runtime; xrizer (bundled into WiVRn's OpenVR compatibility search path)
# translates OpenVR titles like VRChat, Resonite and Beat Saber onto it.
# WayVR (the merged wlx-overlay-s and wayvr-dashboard) is the in-headset overlay
# and desktop/app launcher; WiVRn starts it as soon as the headset connects.
{
  inputs,
  pkgs,
  ...
}:

{
  services.wivrn = {
    enable = true;
    package = inputs.wivrn-solarxr-rewrite.packages.${pkgs.stdenv.hostPlatform.system}.default;
    openFirewall = true;
    highPriority = true;
    autoStart = true;
    steam.importOXRRuntimes = true;
    monadoEnvironment = {
      XRT_PRINT_OPTIONS = "off";
      XRT_COMPOSITOR_LOG = "info";
      XRT_LOG = "info";
      SOLARXR_LOG = "debug";
    };

    config = {
      enable = true;
      json = {
        application = [ pkgs.wayvr ];
      };
    };
  };

  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  environment.systemPackages = [
    pkgs.openxr-loader
    pkgs.monado-vulkan-layers
  ];
}
