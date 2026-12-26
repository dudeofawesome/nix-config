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
      overlays = args.overlays ++ [
        (import ./patches/aerospace.nix)
        (
          _: prev:
          lib.optionalAttrs isDarwin {
            # LLDB invokes `xcrun codesign` to ad-hoc sign its Darwin binaries.
            lldb =
              if prev.lldb.version == "23.1.7" then
                prev.lldb.overrideAttrs (old: {
                  nativeBuildInputs = old.nativeBuildInputs ++ [ prev.darwin.sigtool ];
                })
              else
                lib.warn "Recheck the Darwin LLDB workaround in overlays/pkgs.nix for ${prev.lldb.version}." prev.lldb;
          }
        )
      ];
    }
  );
}
