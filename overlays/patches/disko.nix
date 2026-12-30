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
      head = "8a02990c599215ad66f9cf59313c9b5f8cb20acd";
      base = "2e99380b326b8007a24c3ab27551a9de8c652e1c";
    in
    prev.fetchpatch {
      url = "https://github.com/nix-community/disko/compare/${base}...${head}.diff";
      hash = "sha256-mGmPbuH51i4Z9NIyDd8fF1Fq0a+L8FisSY1pRfT328Q=";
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
