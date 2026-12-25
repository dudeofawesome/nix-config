{
  pkgs-unstable,
  lib,
  config,
  ...
}:
{
  config = lib.mkIf config.host.roles.graphical {
    environment = {
      systemPackages = with pkgs-unstable; [
        iina
        utm
      ];
    };

    homebrew = {
      casks =
        let
          noQuarantine = name: {
            inherit name;
            args = {
              no_quarantine = true;
            };
          };
        in
        [
          "firefox"
          "google-chrome"
          (noQuarantine "qlcolorcode")
          (noQuarantine "quicklook-video")
        ];
    };

    system = {
      defaults = {
        NSGlobalDomain = {
          AppleInterfaceStyleSwitchesAutomatically = true;
        };
      };
    };
  };
}
