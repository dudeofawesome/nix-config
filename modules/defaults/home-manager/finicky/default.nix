{ lib, osConfig, ... }:
{
  programs.finicky = {
    enable = lib.mkDefault osConfig.host.roles.desktop;
    settings = lib.mkDefault (builtins.readFile ./finicky.ts);
  };
}
