{ pkgs-stable, osConfig, ... }:
{
  programs.wezterm = {
    enable = osConfig.host.roles.graphical;
    package = pkgs-stable.wezterm;
    extraConfig = builtins.readFile ./wezterm.lua;
  };
}
