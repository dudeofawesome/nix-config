# Upstream Darwin support: https://github.com/NixOS/nixpkgs/pull/308204
{
  lib,
  prev,
  updaterPkgs ? prev,
}:
let
  upstream = prev.parsec-bin;
  platform = prev.stdenv.hostPlatform;
  url = "https://builds.parsec.app/package/parsec-macos.pkg";
  # The cask tracks the runtime release, not the installer bundle version.
  # renovate: datasource=custom.homebrew-cask depName=parsec-bin packageName=parsec versioning=deb
  releaseTag = "150-105c";
in
if !platform.isDarwin then
  upstream
else if lib.meta.availableOn platform upstream then
  lib.warn "parsec-bin now supports Darwin upstream; remove the local overlay" upstream
else
  prev.stdenvNoCC.mkDerivation {
    pname = "parsec-bin";
    version = "150.101.1";

    src = prev.fetchurl {
      inherit url;
      hash = "sha256-MKooAoclW47MOEVqTt9doZYLGfCK5Mi9huahCi7JKUA=";
    };

    passthru.releaseTag = releaseTag;
    passthru.updateScript = updaterPkgs.writeShellApplication {
      name = "parsec-bin-update";
      runtimeInputs = with updaterPkgs; [
        cacert
        curl
        gnused
        jq
        openssl
        xar
        xmlstarlet
      ];
      text = ''
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        release=$(curl -fsSL https://formulae.brew.sh/api/cask/parsec.json | jq -er .version)
        curl -fsSL "${url}" -o "$tmp/parsec.pkg"
        (cd "$tmp" && xar -xf parsec.pkg PackageInfo)
        version=$(xmlstarlet sel -t -v '/pkg-info/bundle[@id="tv.parsec.www"]/@CFBundleShortVersionString' "$tmp/PackageInfo")
        hash=$(openssl dgst -sha256 -binary "$tmp/parsec.pkg" | openssl base64)
        [[ "$version" =~ ^[0-9.]+$ && "$release" =~ ^[0-9a-zA-Z.-]+$ ]] || exit 1
        sed -i -E \
          -e "s@(releaseTag = )\"[^\"]+\";@\1\"$release\";@" \
          -e "s@(version = )\"[^\"]+\";@\1\"$version\";@" \
          -e "s@(hash = )\"sha256-[^\"]+\";@\1\"sha256-$hash\";@" \
          overlays/patches/parsec-bin.nix
      '';
    };

    nativeBuildInputs = [
      prev.xar
      prev.cpio
    ];
    dontFixup = true; # Preserve the app's code signature.

    unpackPhase = ''
      runHook preUnpack
      xar -xf "$src" Payload
      gzip -dc Payload | cpio -id
      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications" "$out/bin"
      cp -R Parsec.app "$out/Applications/"
      ln -s ../Applications/Parsec.app/Contents/MacOS/parsecd "$out/bin/parsecd"
      runHook postInstall
    '';

    meta = {
      inherit (upstream.meta)
        homepage
        changelog
        description
        license
        mainProgram
        ;
      platforms = lib.platforms.darwin;
    };
  }
