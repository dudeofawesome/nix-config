{
  pkgs,
  lib,
  users,
  osConfig,
  ...
}:
{
  imports = lib.flatten [
  ];

  homebrew = {
    taps = [
    ];
    casks =
      let
        skipSha = name: {
          inherit name;
          args = {
            require_sha = false;
          };
        };
        noQuarantine = name: {
          inherit name;
          args = {
            no_quarantine = true;
          };
        };
      in
      lib.flatten [
        (lib.optionals osConfig.host.roles.desktop [
          # https://github.com/NixOS/nixpkgs/issues/254944
          "1password"
          "affinity-designer"
          "affinity-photo"
          "balenaetcher"
          "firefox"
          "logitech-g-hub"
          "lulu"
          (noQuarantine "middleclick")
          "parsec"
          "plex"
          "plexamp"
          "private-internet-access"
          "workman"
        ])

        (lib.optionals osConfig.host.roles.dev [
          "arduino"
          "dash"
          "docker-desktop"
        ])

        (lib.optionals osConfig.host.roles.gaming [
          "steam"
        ])
      ];
    masApps = {
      # "1password for Safari" = 1569813296;
      # "AdGuard for Safari" = 1440147259;
      # # "Ubiquiti WiFiman" = 1385561119; # I keep on getting an error about the latest version being incompatible…
      # "Microsoft Remote Desktop" = 1295203466;
    };
  };
}
