{
  pkgs,
  lib,
  osConfig,
  ...
}:
{
  config = lib.mkIf (pkgs.stdenv.targetPlatform.isDarwin && osConfig.host.roles.graphical) {
    programs.middleclick = {
      enable = true;

      startAtLogin = true;
      needClick = false;
      fingers = 4;
      allowMoreFingers = true;
    };
  };
}
