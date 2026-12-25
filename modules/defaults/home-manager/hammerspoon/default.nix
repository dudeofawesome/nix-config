{
  pkgs,
  lib,
  osConfig,
  ...
}:
{
  config = lib.mkIf (pkgs.stdenv.targetPlatform.isDarwin && osConfig.host.roles.graphical) {
    targets.darwin = {
      defaults."org.hammerspoon.Hammerspoon" = {
        MJConfigFile = "${./.}/init.lua";
      };
    };
  };
}
