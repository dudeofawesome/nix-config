{ config, lib, ... }:
{
  imports = [ ../defaults/headful/gnome.nix ];

  config = lib.mkIf config.host.roles.graphical {
    services.desktopManager.gnome.enable = lib.mkDefault true;
  };
}
