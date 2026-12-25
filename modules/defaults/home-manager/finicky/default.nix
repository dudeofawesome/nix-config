{ lib, osConfig, ... }:
{
  programs.finicky = {
    enable = lib.mkDefault osConfig.host.roles.graphical;
    settings = lib.mkDefault (builtins.readFile ./finicky.ts);
  };
}
