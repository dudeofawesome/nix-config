{
  lib,
  pkgs,
  osConfig,
  ...
}:
{
  programs.google-chrome = {
    enable = osConfig.host.roles.graphical;
    # Linux reads external extensions from system-managed directories.
    extensions = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      { id = "ddkjiahejlhfcafbddmgiahcphecmpfh"; } # uBlock Origin Lite
      { id = "aeblfdkhhhdcdjpifhhbdiojplfjncoa"; } # 1Password
      { id = "imfcckkmcklambpijbgcebggegggkgla"; } # Monarch Purchase Sync
    ];
  };
}
