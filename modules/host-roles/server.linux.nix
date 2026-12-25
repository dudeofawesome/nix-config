{ config, lib, ... }:
{
  imports = [
    ../defaults/containers/docker.nix
    ../defaults/containers/k8s/k3s.nix
  ];

  config = lib.mkIf config.host.roles.server {
    services.k3s.enable = lib.mkDefault true;
  };
}
