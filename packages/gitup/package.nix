{
  lib,
  fetchurl,
  unzip,
  stdenv,
  nix-update-script,
  ...
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "gitup";
  version = "1.6.0";
  src = fetchurl {
    url = "https://github.com/git-up/GitUp/releases/download/v${finalAttrs.version}/GitUp.zip";
    hash = "sha256-HOwpSaGUTZfPxq72tbWZby/T0P/aVW2htsiYn2Kb/yI=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [ unzip ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/"{bin,Applications}
    mv GitUp.app "$out/Applications/"
    ln -s "$out/Applications/GitUp.app/Contents/SharedSupport/gitup" "$out/bin/gitup"

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--use-github-releases"
    ];
  };

  meta = with lib; {
    description = "The Git interface you've been missing all your life has finally arrived.";
    homepage = "https://gitup.co";
    license = licenses.gpl3;
    # maintainers = with maintainers; [ dudeofawesome ];
    platforms = platforms.darwin;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "gitup";
  };
})
