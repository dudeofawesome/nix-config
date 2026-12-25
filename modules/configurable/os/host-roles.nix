{ lib, ... }: {
  options =
    let
      inherit (lib) mkEnableOption;
    in
    {
      host.roles = {
        cad = mkEnableOption "CAD tools";
        graphical = mkEnableOption "graphical desktop tools";
        dev = mkEnableOption "development tools";
        gaming = mkEnableOption "gaming";
        server = mkEnableOption "server tools & runtimes";
        vm = mkEnableOption "virtual machine guest";
      };
    };
}
