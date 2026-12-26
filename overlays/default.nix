{
  inputs,
  pkgs,
  pkgs-unstable,
  lib,
  ...
}:
{
  nixpkgs.config.packageOverrides =
    prev:
    let
      build-inputs = (
        prev
        // {
          inherit lib;
        }
      );
      customPackages = import ../packages { inherit lib; } build-inputs;
    in
    customPackages
    // {
      fishPlugins = prev.fishPlugins // {
        osx = {
          name = "osx";
          src = inputs.fish-osx;
        };
        node-binpath = {
          name = "node-binpath";
          src = inputs.fish-node-binpath;
        };
        node-version = {
          name = "node-version";
          src = inputs.fish-node-version;
        };
        shell-integrations = {
          name = "shell-integrations";
          src = inputs.fish-shell-integrations;
        };
        editor-updater = {
          name = "editor-updater";
          src = inputs.fish-editor-updater;
        };
        nvm-fish = {
          name = "nvm.fish";
          src = inputs.fish-nvm;
        };
      };

      vimPlugins = prev.vimPlugins // {
        vim-lumen = inputs.vim-lumen;
      };

      dotfiles = {
        dudeofawesome = inputs.dudeofawesome_dotfiles;
        upaymeifixit = inputs.upaymeifixit_dotfiles;
      };
    };

  nixpkgs.overlays = [
    inputs.nur.overlays.default

    (import ./patches/k3s.nix)

    (final: prev: {
      podman =
        if prev.stdenv.targetPlatform.isDarwin then
          prev.callPackage ./podman.nix {
            podman = prev.podman;
            podman-mac-helper = final.podman-mac-helper;
            krunkit = if final ? krunkit then final.krunkit else null;
          }
        else
          prev.podman;

      scrutiny-collector = import ./patches/scrutiny-collector.nix { inherit lib prev; };
      parsec-bin = import ./patches/parsec-bin.nix { inherit lib prev; };
      plex-desktop = import ./patches/plex-desktop.nix { inherit lib prev; };
      plexamp = import ./patches/plexamp.nix { inherit lib prev; };
      disko = import ./patches/disko.nix { inherit lib prev; };

      decky-openrgb = inputs.decky-openrgb.packages.${final.stdenv.hostPlatform.system}.decky-openrgb;

      solidcraft =
        pkgs-unstable.callPackage "${inputs.solidcraft}/pkgs/by-name/so/solidcraft/package.nix"
          { };
    })

    # TODO: create overlays to make programs recognize configs in XDG's ~/.config
    # (final: prev: {
    #   # Respect XDG conventions, damn it!
    #   # https://github.com/hlissner/dotfiles/blob/089f1a9da9018df9e5fc200c2d7bef70f4546026/modules/hardware/nvidia.nix
    #   (writeScriptBin "nvidia-settings" ''
    #     #!${stdenv.shell}
    #     mkdir -p "$XDG_CONFIG_HOME/nvidia"
    #     exec ${config.boot.kernelPackages.nvidia_x11.settings}/bin/nvidia-settings --config="$XDG_CONFIG_HOME/nvidia/settings"
    #   '')
    # })
  ];
}
