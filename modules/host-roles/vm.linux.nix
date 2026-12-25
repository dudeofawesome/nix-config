{
  pkgs,
  lib,
  config,
  owner,
  ...
}:
let
  gnome = config.services.desktopManager.gnome.enable;
in
{
  config = lib.mkIf config.host.roles.vm {
    environment.systemPackages = with pkgs; [
      spice-vdagent
      phodav
    ];

    programs.gnome.autoLoginEnable = lib.mkDefault gnome;

    services = {
      qemuGuest.enable = true;
      spice-vdagentd.enable = true;
      spice-webdavd.enable = true;
      getty.autologinUser = lib.mkIf (!gnome) (lib.mkDefault owner);
      getty.greetingLine = ''
        >>> Welcome to NixOS ${config.system.nixos.label} (\m) - \l
        >>> \n \4
      '';
    };
  };
}
