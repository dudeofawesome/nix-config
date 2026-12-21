inputs: system:
let
  lib = inputs.nixpkgs-linux-stable.lib;
  inherit (lib.systems.elaborate system) isDarwin;
  args = {
    inherit system;
    config.allowUnfree = true;
    overlays = [ inputs.nix4vscode.overlays.default ];
  };
in
{
  pkgs-stable =
    if isDarwin then
      (import inputs.nixpkgs-darwin-stable args)
    else
      (import inputs.nixpkgs-linux-stable args);
  pkgs-unstable = import inputs.nixpkgs-unstable (
    args
    // {
      overlays = args.overlays ++ [ (import ./patches/aerospace.nix) ];
    }
  );
}
