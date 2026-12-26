# Upstream Darwin support: https://github.com/NixOS/nixpkgs/pull/308204
{ lib, prev }:
let
  upstream = prev.parsec-bin;
  platform = prev.stdenv.hostPlatform;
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
      url = "https://builds.parsec.app/package/parsec-macos.pkg";
      hash = "sha256-MKooAoclW47MOEVqTt9doZYLGfCK5Mi9huahCi7JKUA=";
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
