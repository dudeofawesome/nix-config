final: prev:
let
  # https://github.com/NixOS/nixpkgs/pull/601806
  update =
    let
      # renovate: github-pr-patch=NixOS/nixpkgs/pull/601806
      head = "bc3d3dc91a58f29bc6d6b7cf49339a4ba6453f7b";
      base = "09dc63daaa2c3f5e96acefafb2203d287b7b958b";
    in
    prev.fetchpatch {
      url = "https://github.com/NixOS/nixpkgs/compare/${base}...${head}.diff";
      includes = [ "pkgs/by-name/ae/aerospace/package.nix" ];
      hash = "sha256-ZMQXFCQ7lj4o1H2DnqezpUpj7UCDpZeqJyfscBdaSCY=";
    }; # renovate: end-pr-patch

  # The PR changes the nixpkgs recipe, not the prebuilt app.
  recipe = prev.applyPatches {
    src = prev.path + "/pkgs/by-name/ae/aerospace";
    patches = [ update ];
    patchFlags = [ "-p5" ];
  };
in
{
  aerospace =
    if prev.aerospace.version == "0.21.3-Beta" then
      final.callPackage "${recipe}/package.nix" { }
    else
      prev.lib.warn "nixpkgs now provides AeroSpace ${prev.aerospace.version}. Remove the unused patch in overlays/patches/aerospace.nix and its import in overlays/pkgs.nix." prev.aerospace;
}
