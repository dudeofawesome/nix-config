{
  lib,
  prev,
  updaterPkgs ? prev,
}:
let
  upstream = prev.plex-desktop;
  platform = prev.stdenv.hostPlatform;
  # renovate: datasource=custom.homebrew-cask depName=plex-desktop packageName=plex
  version = "1.115.0.426";
  buildId = "4e960a1d";
  release = "${version}-${buildId}";
in
if !platform.isDarwin then
  upstream
else if lib.meta.availableOn platform upstream then
  lib.warn "plex-desktop now supports Darwin upstream; remove the local overlay" upstream
else
  prev.stdenvNoCC.mkDerivation {
    pname = "plex-desktop";
    inherit version;

    src = prev.fetchurl {
      url = "https://downloads.plex.tv/plex-desktop/${release}/macos/Plex-${release}-universal.zip";
      sha256 = "273fbc9b36938772abc5c5579923d758a6c9c158cd1d9c0f0689627d5f1af14f";
    };

    passthru.updateScript = updaterPkgs.writeShellApplication {
      name = "plex-desktop-update";
      runtimeInputs = with updaterPkgs; [
        cacert
        curl
        gnused
        jq
      ];
      text = ''
        cask=$(curl -fsSL https://formulae.brew.sh/api/cask/plex.json)
        build=$(jq -er --arg version "${version}" '
          .version | split(",") | select(.[0] == $version) | .[1] | select(test("^[a-f0-9]+$"))
        ' <<< "$cask")
        hash=$(jq -er '.sha256 | select(test("^[a-f0-9]{64}$"))' <<< "$cask")
        sed -i -E \
          -e "s/buildId = \"[a-f0-9]+\";/buildId = \"$build\";/" \
          -e "s/sha256 = \"[a-f0-9]{64}\";/sha256 = \"$hash\";/" \
          overlays/patches/plex-desktop.nix
      '';
    };

    nativeBuildInputs = [ prev.unzip ];
    sourceRoot = ".";
    dontFixup = true; # Preserve the app's code signature.

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications"
      mv Plex.app "$out/Applications/"
      runHook postInstall
    '';

    meta = {
      inherit (upstream.meta) homepage description license;
      platforms = lib.platforms.darwin;
    };
  }
