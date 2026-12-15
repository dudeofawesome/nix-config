{ lib, prev }:
let
  # PR #1265 builds on #1258's already-unlocked check, absent in Disko 1.13.0.
  alreadyUnlockedPatch =
    let
      # renovate: github-pr-patch=nix-community/disko/pull/1258
      head = "6795806dbc34b14235736b19bee78f97c1f4f044";
      base = "d405a179887d52b24c0ddd31e09a150bd1f66779";
    in
    prev.fetchpatch {
      url = "https://github.com/nix-community/disko/compare/${base}...${head}.diff";
      includes = [ "lib/types/bcachefs_filesystem.nix" ];
      hash = "sha256-bMObjAT9zuxd+drM5YWMT5LMcMDxkUG07XIPFx8f9GY=";
    }; # renovate: end-pr-patch
  unlockOncePatch =
    let
      # renovate: github-pr-patch=nix-community/disko/pull/1265
      head = "e2bc980116461435788623b7493ccab4fe49e803";
      base = "5ba0c9555c28685e57fa54c7a25e42c7efdbfc8d";
    in
    prev.fetchpatch {
      url = "https://github.com/nix-community/disko/compare/${base}...${head}.diff";
      hash = "sha256-9ODWh9KXvc1aDh0XnQGXiaGQD8iVdnfIA/FPNOpVK5M=";
    }; # renovate: end-pr-patch
in
assert lib.assertMsg (
  !lib.versionOlder "1.13.0" prev.disko.version
) "Recheck Disko PRs #1258 and #1265 before applying these backports to a newer release.";
prev.disko.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [
    alreadyUnlockedPatch
    unlockOncePatch
  ];
})
