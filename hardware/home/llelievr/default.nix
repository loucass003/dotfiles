{
  config,
  inputs,
  pkgs,
  lib,
  ...
}:

let
  modules = ../../../home-modules;
in
{
  imports = [
    (modules + /commons.nix)
    (modules + /shell.nix)
    (modules + /gnome)
  ];

  home.username = "llelievr";
  home.homeDirectory = "/home/llelievr";

  home.stateVersion = "24.11";

  programs.home-manager.enable = true;
}
