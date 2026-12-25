{
  lib,
  stdenv,
  fetchFromGitHub,
  nix-update-script,
  ...
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "asimov";
  version = "0.13.0";

  src = fetchFromGitHub {
    owner = "stevegrunwell";
    repo = "asimov";
    rev = "v${finalAttrs.version}";
    hash = "sha256-pqBi9JxrkNcOmEdz22Hw1h7piuc1+Tokmz5F0FOFO3k=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/asimov "$out/bin/asimov"
    mkdir -p "$out/libexec/asimov" "$out/share/asimov"
    cp -R lib/asimov/. "$out/libexec/asimov/"
    cp -R data/. "$out/share/asimov/"
    # install -Dm644 com.stevegrunwell.asimov.plist \
    #   "$out/Library/LaunchAgents/com.stevegrunwell.asimov.plist"

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--flake" ];
  };

  meta = {
    description = "Automatically exclude development dependencies from Time Machine backups";
    homepage = "https://github.com/stevegrunwell/asimov";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "asimov";
  };
})
