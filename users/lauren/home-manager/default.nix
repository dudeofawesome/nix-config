{ lib, pkgs-unstable, ... }:
{
  imports = [
    ../../../modules/defaults/home-manager
    ../../../modules/defaults/home-manager/gnome.nix

    ./vscode

    ../../dudeofawesome/home-manager/shells.nix
  ];

  home.stateVersion = "23.05";
}
