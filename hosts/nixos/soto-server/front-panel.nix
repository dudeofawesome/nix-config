# Front-panel LCD: days since each offsite backup disk last completed
# ("A 3d  B 12d"), or the pool's state when `storage` isn't healthy.
# Written through the iDRAC's in-band IPMI (/dev/ipmi0), so it needs no
# network or credentials. Refreshed hourly and after each offsite run
# (offsite-backup.nix records the completion times). The panel's color can't
# be set: amber means the iDRAC itself sees a hardware fault.
{ config, pkgs, ... }:
let
  front-panel-status = pkgs.writeShellApplication {
    name = "front-panel-status";
    runtimeInputs = [
      pkgs.ipmitool
      pkgs.coreutils
      config.boot.zfs.package
    ];
    text = ''
      days() {
        local f=/var/lib/offsite-backup/$1.last
        if [ -r "$f" ]; then
          echo "$((($(date +%s) - $(cat "$f")) / 86400))d"
        else
          echo "?"
        fi
      }
      if [ "$(zpool status -x storage)" = "pool 'storage' is healthy" ]; then
        text="A $(days backup-a)  B $(days backup-b)"
      else
        text="POOL $(zpool list -H -o health storage)"
      fi
      echo "front panel: $text"
      ipmitool delloem lcd set mode userdefined "$text"
    '';
  };
in
{
  boot.kernelModules = [
    "ipmi_devintf"
    "ipmi_si"
  ];

  systemd.services.front-panel-status = {
    description = "Show offsite backup age or pool state on the front-panel LCD";
    after = [ "zfs-import-storage.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${front-panel-status}/bin/front-panel-status";
    };
  };

  systemd.timers.front-panel-status = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "1h";
    };
  };
}
