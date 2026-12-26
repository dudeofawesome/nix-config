{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.middleclick;
in
{
  options.programs.middleclick = {
    enable = lib.mkEnableOption "MiddleClick trackpad and Magic Mouse gestures";
    package = lib.mkPackageOption pkgs "middleclick" { };

    startAtLogin = lib.mkEnableOption "starting MiddleClick at login";

    needClick = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to require a physical click instead of a tap.";
    };

    fingers = lib.mkOption {
      type = lib.types.ints.positive;
      default = 3;
      description = "Number of fingers required for a middle click.";
    };

    allowMoreFingers = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether gestures with more than the configured number of fingers also count.";
    };
  };

  config = lib.mkIf (cfg.enable && pkgs.stdenv.hostPlatform.isDarwin) {
    home.packages = [ cfg.package ];

    targets.darwin.defaults."art.ginzburg.MiddleClick" = {
      inherit (cfg) needClick fingers allowMoreFingers;
    };

    launchd.agents.middleclick = lib.mkIf cfg.startAtLogin {
      enable = true;
      config = {
        ProgramArguments = [
          "/usr/bin/open"
          "-gj"
          "${cfg.package}/Applications/MiddleClick.app"
        ];
        RunAtLoad = true;
      };
    };
  };
}
