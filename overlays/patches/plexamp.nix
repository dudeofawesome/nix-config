# Adapted from https://github.com/NixOS/nixpkgs/pull/354657 for the Tauri releases.
{
  lib,
  prev,
  updaterPkgs ? prev,
}:
let
  upstream = prev.plexamp;
  platform = prev.stdenv.hostPlatform;
  arch = platform.parsed.cpu.name;
  # renovate: datasource=custom.homebrew-cask depName=plexamp packageName=plexamp
  version = "5.0.2";
  urlFor = cpu: "https://plexamp.plex.tv/desktop/Plexamp-${version}-${cpu}.dmg";
  hashes = {
    aarch64 = "1315f824f7ee7053ebe133481ec0375bbaa74fc8d19b987e9da2dec7f0e9175d";
    x86_64 = "043e9c5f5def721fd08b2ef4a7daea963c21437068338b999099d23f499e845a";
  };
in
if !platform.isDarwin then
  upstream
else if lib.meta.availableOn platform upstream then
  lib.warn "plexamp now supports Darwin upstream; remove the local overlay" upstream
else
  prev.stdenvNoCC.mkDerivation {
    pname = "plexamp";
    inherit version;

    src = prev.fetchurl {
      url = urlFor arch;
      sha256 = hashes.${arch};
    };

    passthru.updateScript = updaterPkgs.writeShellApplication {
      name = "plexamp-update";
      runtimeInputs = with updaterPkgs; [
        cacert
        curl
        coreutils
        gnused
      ];
      text = lib.concatMapStringsSep "\n" (cpu: ''
        hash=$(curl -fsSL "${urlFor cpu}" | sha256sum | cut -d ' ' -f1)
        sed -i "s/${hashes.${cpu}}/$hash/" overlays/patches/plexamp.nix
      '') (builtins.attrNames hashes);
    };

    nativeBuildInputs = [ prev.undmg ];
    sourceRoot = ".";
    dontFixup = true; # Preserve the app's code signature.

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications"
      cp -R Plexamp.app "$out/Applications/"
      runHook postInstall
    '';

    meta = {
      inherit (upstream.meta) homepage description license;
      platforms = lib.platforms.darwin;
    };
  }
