{
  pkgs,
  config,
  lib,
  ...
}:
{
  config = lib.mkIf config.host.roles.server {
    environment.systemPackages = with pkgs; [
      # Utilities
      lynx
      ncdu
    ];
  };
}
