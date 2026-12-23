{
  pkgs,
  pkgs-unstable,
  lib,
  machine-class,
  config,
  osConfig,
  ...
}:
{
  imports = lib.flatten [
    (lib.optionals (machine-class == "pc") [
      ../../../modules/presets/home-manager/paciolan
      ../../../modules/defaults/home-manager/1password-gui.nix
      ../../../modules/defaults/home-manager/finicky
      ../../../modules/defaults/home-manager/fork.nix
      ../../../modules/defaults/home-manager/gnome.nix
      ../../../modules/defaults/home-manager/gitup.nix
      ../../../modules/defaults/home-manager/google-earth-pro.nix
      ../../../modules/defaults/home-manager/llms/codex.nix
      ../../../modules/defaults/home-manager/moonlight.nix
      ../../../modules/defaults/home-manager/wezterm

      ../../dudeofawesome/home-manager/browsers.nix
      ../../dudeofawesome/home-manager/zed-editor
    ])

    ../../../modules/defaults/home-manager
    ../../../modules/defaults/home-manager/docker-desktop.nix

    ./shells.nix
    ./llms
  ];

  home = {
    # It is occasionally necessary for Home Manager to change configuration
    # defaults in a way that is incompatible with stateful data. This could, for
    # example, include switching the default data format or location of a file.
    #
    # The state version indicates which default settings are in effect and will
    # therefore help avoid breaking program configurations. Switching to a
    # higher state version typically requires performing some manual steps,
    # such as data conversion or moving files.
    stateVersion = "23.05"; # Did you read the comment?

    packages =
      with pkgs-unstable;
      lib.flatten [
        gitlab-ci-ls
        (lib.optional pkgs.stdenv.targetPlatform.isDarwin pkgs.launchcontrol)
      ];

    keyboard = {
      layout = "us";
      variant = "dvorak";
    };
  };

  programs = {
    kubectl.enable = osConfig.host.roles.dev;

    ssh = {
      settings = {
        "sftp-aws.paciolan.info" = {
          User = "pacsftp-shift4";
          IdentityFile = "~/.ssh/sftp-aws.paciolan.com_rsa";
        };
        "files.shift4.com" = {
          User = "joshuagibbs";
          IdentityFile = "~/.ssh/files.shift4.com_rsa";
        };

        "gibbs.tk".User = "upaymeifixit";
        "Joshs-Notebook.local".User = "Josh";
        "home.powell.place".User = "josh";
        "router" = {
          User = "root";
          HostName = "10.0.0.1";
        };
        "terracompute" = {
          User = "vast";
          HostName = "10.50.0.2";
        };
        "soto-server" = {
          User = "josh";
          HostName = "10.0.1.10";
        };
        # My Paciolan UnDep VM
        "10.231.22.204" = {
          User = "psi";
          IdentityAgent = "none";
          IdentityFile = "~/.ssh/paciolan_automation_ed25519";
          IdentitiesOnly = true;
        };
      };
    };

    git = {
      settings.user = {
        name = "Josh Gibbs";
        email = "josh@gibbs.tk";
      };

      signing.key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICWpH2swLUhFYS8ffRP7bviAwTroqaCACeAcp6kAtyO0";

      includes = [
        {
          condition = "gitdir:~/git/Paciolan/";
          contents = {
            user = {
              email = "joshuagibbs@paciolan.com";
            };
          };
        }
      ];
    };

    _1password-cli = {
      enable = osConfig.host.roles.desktop;
      package = pkgs-unstable._1password-cli;
    };
    _1password-gui = {
      enable = osConfig.host.roles.desktop;
      package = pkgs-unstable._1password-gui;
      extraConfig."keybinds.quickAccess" = "Shift+CommandOrControl+Space";
    };

    # I'm using brew instead due to permission and deep linking issues when installed via nix
    zoom-us.enable = false;

    glab = {
      settings.hosts."gitlabdev.paciolan.info".user = "joshuagibbs";
      hostTokenSecrets."gitlabdev.paciolan.info" = "users/josh/glab/paciolan/api_token";
    };

    dock = {
      enable = true;

      apps = lib.flatten [
        "/Applications/Google Chrome.app"
        "/Applications/Spotify.app"
        "${config.home.homeDirectory}/Applications/Chrome Apps.localized/Gmail.app"
        "/Applications/Microsoft Outlook.app"
        "/Applications/zoom.us.app"
        config.programs.slack
        "/Applications/Caprine.app"
        "/Applications/Signal.app"
        "/System/Applications/Messages.app"
        "/Applications/Discord.app"
        "/Applications/Visual Studio Code.app"
        config.programs.tableplus
        config.programs.git-fork
        "${pkgs.postman}/Applications/Postman.app"
        "/Applications/Todoist.app"
        "/System/Applications/Notes.app"
        "/System/Applications/iPhone Mirroring.app"
      ];

      others = {
        # ~/Downloads
        "${config.home.homeDirectory}/Downloads/" = {
          fileType = "2";
          arrangement = "1";
          displayAs = "0";
          showAs = "1";
          arrangement2 = "2";
        };
      };
    };

    thaw.enable = true;

    postico.enable = pkgs.stdenv.targetPlatform.isDarwin;
  };

  services.asimov.enable = true;

  # services.home-manager.autoUpgrade.enable = true;
  # specialisation.linux.configuration = {};

  targets = lib.mkIf pkgs.stdenv.targetPlatform.isDarwin {
    darwin = {
      search = "Google";

      defaults = {
        "com.apple.dock" = {
          minimize-to-application = false;
        };

        "com.apple.finder" = {
          AppleShowAllFiles = false;
        };
      };
    };
  };

  programs.finicky = {
    enable = true;
    settings = builtins.readFile ./finicky.js;
  };
}
