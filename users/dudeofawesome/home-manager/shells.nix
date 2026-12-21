{ pkgs, osConfig, ... }:
{
  programs = {
    atuin = {
      enable = true;
      settings.sync_address = "https://atuin.orleans.io";
    };

    fish.plugins =
      with pkgs.fishPlugins;
      map (pkg: { inherit (pkg) name src; }) [
        nvm-fish
      ];

    moor.enable = true;

    devenv = {
      enable = osConfig.host.roles.dev;
      enableFishIntegration = true;
    };

    process-compose = {
      enable = osConfig.host.roles.dev;

      settings = {
        theme = "Default";
        sort = {
          by = "NAME";
          isReversed = false;
        };
      };

      shortcuts = {
        help.shortcut = "?";
        full_screen.shortcut = "F1";
        log_screen.shortcut = "F2";
        process_screen.shortcut = "F3";
        process_scale.shortcut = "F20";
        process_info.shortcut = "F7";
        process_start.shortcut = "F8";
        process_stop.shortcut = "F9";
      };
    };
  };
}
