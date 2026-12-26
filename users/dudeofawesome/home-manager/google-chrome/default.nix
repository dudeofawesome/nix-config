{ ... }: {
  programs.google-chrome = {
    enable = true;
    extensions = [
      { id = "cjpalhdlnbpafiamejdnhcphjbkeiagm"; } # uBlock Origin
      { id = "aeblfdkhhhdcdjpifhhbdiojplfjncoa"; } # 1Password
      { id = "imfcckkmcklambpijbgcebggegggkgla"; } # Monarch Purchase Sync
    ];
  };
}
