{
  pkgs,
  lib,
  users,
  config,
  ...
}:
{
  homebrew = {
    taps = [
    ];
    casks = lib.flatten [
      (lib.optionals config.host.roles.graphical [
        # https://github.com/NixOS/nixpkgs/issues/254944
        "1password"
        "affinity-designer"
        "affinity-photo"
        "balenaetcher"
        "logitech-g-hub"
        "private-internet-access"
        "workman"
      ])

      (lib.optionals config.host.roles.dev [
        "docker-desktop"
      ])

      (lib.optionals config.host.roles.cad [
        "autodesk-fusion"
      ])

      (lib.optionals config.host.roles.gaming [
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
