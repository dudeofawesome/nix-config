{
  lib,
  stdenv,
  fetchFromGitHub,
  nix-update-script,
  ...
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "asimov";
  version = "0.14.0";

  src = fetchFromGitHub {
    owner = "stevegrunwell";
    repo = "asimov";
    rev = "v${finalAttrs.version}";
    hash = "sha256-KvgCkzAnV4mpmJkJl+uaZsA8Ixs5o1I7x6J51LoqN9Y=";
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
