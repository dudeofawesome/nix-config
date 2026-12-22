# Front-panel LCD, at most 14 characters (longer text scrolls): days since
# each offsite backup disk last completed and how full the pool is
# ("A3d B12d 21%"). While a disk refreshes: its progress ("B copy 45%", then
# "B check 45%"). When `storage` isn't healthy: its state ("POOL DEGRADED").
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
      age() {
        local f=/var/lib/offsite-backup/$1.last
        if [ -r "$f" ]; then
          echo "$((($(date +%s) - $(cat "$f")) / 86400))d"
        else
          echo "?"
        fi
      }
      # The pool an offsite run is working on, if any (offsite-backup.nix).
      running=""
      for f in /run/offsite-backup/*.phase; do
        [ -e "$f" ] && running=$(basename "$f" .phase)
      done

      if [ "$(zpool status -x storage)" != "pool 'storage' is healthy" ]; then
        text="POOL $(zpool list -H -o health storage)"
      elif [ -n "$running" ]; then
        p=/run/offsite-backup/$running
        name=''${running#backup-}
        name=''${name^^}
        if [ "$(cat "$p.phase")" = check ]; then
          pct=$(zpool status "$running" | sed -n 's/.* \([0-9]*\)[0-9.]*% done.*/\1/p')
          text="$name check ''${pct:-0}%"
        elif [ -s "$p.total" ] && [ "$(cat "$p.total")" -gt 0 ]; then
          done=$(($(zpool list -Hp -o alloc "$running") - $(cat "$p.start")))
          pct=$((done * 100 / $(cat "$p.total")))
          [ "$pct" -lt 0 ] && pct=0
          [ "$pct" -gt 99 ] && pct=99
          text="$name copy $pct%"
        else
          text="$name copy"
        fi
      else
        text="A$(age backup-a) B$(age backup-b) $(zpool list -H -o capacity storage)"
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
