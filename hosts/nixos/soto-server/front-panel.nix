# Front-panel LCD: days since each offsite backup disk last completed and
# how full the pool is ("A 3d B 12d 21%"). While a disk is refreshing, its
# entry shows live progress instead: data copied so far ("B cp 37G"), then
# the scrub ("B ck 45%"). When `storage` isn't healthy: its state.
# Written through the iDRAC's in-band IPMI (/dev/ipmi0), so it needs no
# network or credentials. Refreshed every minute and after each offsite run
# (offsite-backup.nix records the completion times). The panel's color can't
# be set: amber means the iDRAC itself sees a hardware fault.
{ config, pkgs, ... }:
let
  front-panel-status = pkgs.writeShellApplication {
    name = "front-panel-status";
    runtimeInputs = [
      pkgs.ipmitool
      pkgs.coreutils
      pkgs.gnused
      config.boot.zfs.package
    ];
    text = ''
      disk() {
        local pool=$1 p=/run/offsite-backup/$1 f=/var/lib/offsite-backup/$1.last
        if [ -r "$p.phase" ] && [ "$(cat "$p.phase")" = check ]; then
          echo "ck $(zpool status "$pool" | sed -n 's/.* \([0-9.]*\)% done.*/\1/p' | cut -d. -f1)%"
        elif [ -r "$p.phase" ]; then
          echo "cp $((($(zpool list -Hp -o alloc "$pool") - $(cat "$p.start")) / 1000000000))G"
        elif [ -r "$f" ]; then
          echo "$((($(date +%s) - $(cat "$f")) / 86400))d"
        else
          echo "?"
        fi
      }
      if [ "$(zpool status -x storage)" = "pool 'storage' is healthy" ]; then
        text="A $(disk backup-a) B $(disk backup-b) $(zpool list -H -o capacity storage)"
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
      OnUnitActiveSec = "1min";
    };
  };
}
