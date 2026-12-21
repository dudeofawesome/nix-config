{
  pkgs,
  lib,
  osConfig,
  ...
}:
{
  config = lib.mkIf pkgs.stdenv.targetPlatform.isDarwin {
    programs.gitup = {
      enable = osConfig.host.roles.dev;

      externalTerminal = "iTerm";
      diffGeneration = "ignoreWhitespaceAmount";
    };
  };
}
