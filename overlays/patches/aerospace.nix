final: prev:
let
  # https://github.com/NixOS/nixpkgs/pull/601806
  update =
    let
      # renovate: github-pr-patch=NixOS/nixpkgs/pull/601806
      head = "73129f83732727b888641a1ceee6ad9e8f5d3abf";
      base = "63a419783d5c5c899846b90c9dcdb1e2825cf652";
    in
    prev.fetchpatch {
      url = "https://github.com/NixOS/nixpkgs/compare/${base}...${head}.diff";
      includes = [ "pkgs/by-name/ae/aerospace/package.nix" ];
      hash = "sha256-Bd7XXsCZIZJUqJlsSaxYxZ5qNFCzzaXnsQg2nvbyN34=";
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
