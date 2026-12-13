params:
let
  inputs = params.inputs;
  users = params.users;
in
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    users = builtins.mapAttrs (key: val: val.home-manager) users;
    extraSpecialArgs = params;
    sharedModules = [
      inputs.sops.homeManagerModules.sops
      inputs.op-shell-plugins.hmModules.default
      inputs.pslinkd.homeManagerModules.default

      ./configurable/home-manager/default.nix
    ];
  };

  # home-manager recommends setting this: https://nix-community.github.io/home-manager/options.xhtml#opt-xdg.portal.enable
  environment.pathsToLink = [
    "/share/xdg-desktop-portal"
    "/share/applications"
  ];
}
