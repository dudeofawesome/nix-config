{ pkgs, osConfig, ... }:
{
  config = {
    programs.git-fork = {
      enable = pkgs.stdenv.targetPlatform.isDarwin && osConfig.host.roles.dev;
    };
  };
}
