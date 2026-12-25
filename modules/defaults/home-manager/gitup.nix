{
  pkgs,
  lib,
  osConfig,
  ...
}:
{
  config = lib.mkIf pkgs.stdenv.targetPlatform.isDarwin {
    programs.gitup = {
      enable = with osConfig.host.roles; dev && graphical;

      externalTerminal = "iTerm";
      diffGeneration = "ignoreWhitespaceAmount";
    };
  };
}
