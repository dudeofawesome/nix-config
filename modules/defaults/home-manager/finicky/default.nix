{ lib, osConfig, ... }:
{
  programs.finicky = {
    enable = osConfig.host.roles.desktop;
    settings = lib.mkDefault (builtins.readFile ./finicky.ts);
  };
}
