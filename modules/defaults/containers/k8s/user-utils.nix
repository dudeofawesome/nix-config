{
  pkgs,
  config,
  lib,
  ...
}:
{
  environment.systemPackages = lib.mkIf (with config.host.roles; dev || server) (
    with pkgs;
    [
      fluxcd
      helmsman
      kubectl
      kubectx
      kubernetes-helm
      kubeseal
    ]
  );
}
