# Offsite backup disks: single-disk ZFS pools named `backup-a` / `backup-b`.
#
# The disks live in their original WD Elements enclosures and plug into a USB 3
# port (a bay works too). When one appears, udev starts
# `offsite-backup@backup-a.service`, which imports the pool, replicates every
# `storage` dataset as raw (still encrypted) incremental sends, scrubs the
# disk, exports the pool and logs "complete; the disk can be removed". To
# know when this run is done, check `systemctl status offsite-backup@backup-a`
# (`activating` while it runs, `inactive (dead) since <time>` after this
# run's export, `failed` on failure), or follow only new lines with
# `journalctl -f -n 0 -u offsite-backup@backup-a` started before plugging in.
# Plain `journalctl -u` also shows earlier runs' "complete" lines. In a bay, the
# carrier's status LED also blinks green when done and amber on failure; a
# USB disk has no LED.
#
# Create a backup pool through the enclosure, never in a bay: the Elements
# bridge hides the last 32 MiB of the disk, so a pool made in a bay (sized to
# the whole disk) cannot be read over USB. One made over USB fits in a bay.
# Once, on the server, with the disk plugged in over USB:
#   zpool create -o ashift=12 -O compression=zstd -O atime=off -O canmount=off \
#     -O mountpoint=none backup-a /dev/disk/by-id/usb-WD_Elements_<id>-0:0
#   zpool export backup-a
# Creating the pool fires the udev trigger while it is still imported, so that
# first run fails harmlessly; after the export, re-plug the disk (or
# `udevadm trigger --action=add /dev/sdX1`) to start the first fill.
{ config, pkgs, ... }:
let
  offsite-backup = pkgs.writeShellApplication {
    name = "offsite-backup";
    runtimeInputs = [
      config.boot.zfs.package
      pkgs.sanoid # provides syncoid
      pkgs.util-linux
      pkgs.systemd
      pkgs.coreutils
      pkgs.gawk
      pkgs.gnused
      pkgs.gnugrep
      pkgs.curl
    ];
    text = ''
      pool="$1"
      case "$pool" in
        backup-[a-z]) ;;
        *) echo "refusing to use '$pool' as an offsite pool" >&2; exit 1 ;;
      esac

      # Bay LEDs. The kernel exposes the backplane's slots under
      # /sys/class/enclosure, and on this PERC in passthrough mode a disk's
      # SCSI target id is its slot number.
      enclosure=""
      slot=""
      led() {
        [ -n "$enclosure" ] || return 0
        [ -e "$enclosure/$slot/$1" ] && echo "$2" > "$enclosure/$slot/$1" || true
      }
      imported=""
      progress=/run/offsite-backup/$pool # read by front-panel.nix
      mkdir -p /run/offsite-backup
      notify() {
        curl -fsS -o /dev/null -H "Title: $1" -H "Tags: $2" -d "$3" \
          "https://ntfy.sh/$(cat ${
            config.sops.secrets."hosts/nixos/soto-server/ntfy_topic".path
          })" || true
      }
      failed() {
        echo "offsite backup to $pool FAILED" >&2
        rm -f "$progress".*
        notify "$pool backup FAILED" warning "journalctl -u offsite-backup@$pool has the details."
        # Only export a pool this run imported; one imported by hand stays put.
        if [ -n "$imported" ]; then zpool export "$pool" 2>/dev/null || true; fi
        led fault 1
      }
      trap failed ERR

      echo "importing $pool"
      zpool import -N "$pool"
      imported=1
      zpool list -Hp -o alloc "$pool" > "$progress.start"
      echo copy > "$progress.phase"
      disk=$(zpool list -vHP "$pool" | awk 'NR == 2 { print $1 }')
      blk=$(basename "$(readlink -f "$disk")" | sed 's/[0-9]*$//')
      addr=$(basename "$(readlink -f "/sys/block/$blk/device")") # host:channel:target:lun
      # Only a disk on the same SCSI host and channel as a backplane is in a
      # bay; a USB disk has its own host, and its target id is not a slot.
      for e in /sys/class/enclosure/*; do
        if [ "$(basename "$e" | cut -d: -f1-2)" = "$(echo "$addr" | cut -d: -f1-2)" ]; then
          enclosure=$e
          slot=$(echo "$addr" | cut -d: -f3)
        fi
      done
      if [ -n "$enclosure" ]; then
        echo "$pool is $disk in bay $slot"
      else
        echo "$pool is $disk (not in a bay; no LED)"
      fi
      led locate 0
      led fault 0

      # Size of this run's sends, so front-panel.nix can show a percentage.
      # Per dataset, what syncoid will send: an incremental from the newest
      # snapshot the backup already has, or (new dataset) the oldest snapshot
      # in full plus the incrementals up to the newest. No estimate (and no
      # percentage) when only a bookmark is in common.
      estimate_total() {
        local total=0 ds oldest newest common size guids
        for ds in $(zfs list -H -o name -r -t filesystem storage); do
          newest=$(zfs list -H -o name -t snapshot -s createtxg -d 1 "$ds" | tail -n 1)
          [ -n "$newest" ] || continue
          if guids=$(zfs list -H -o guid -t snapshot -d 1 "$pool/$ds" 2>/dev/null); then
            common=$(zfs list -H -o name,guid -t snapshot -s createtxg -d 1 "$ds" |
              awk -v g="$guids" 'BEGIN { n = split(g, a, "\n"); for (i = 1; i <= n; i++) t[a[i]] = 1 } ($2 in t) { c = $1 } END { print c }')
            [ -n "$common" ] || return 1
            [ "$common" = "$newest" ] && continue
            size=$(zfs send -nvPw -I "$common" "$newest" | awk '$1 == "size" { print $2 }')
          else
            oldest=$(zfs list -H -o name -t snapshot -s createtxg -d 1 "$ds" | head -n 1)
            size=$(zfs send -nvPw "$oldest" | awk '$1 == "size" { print $2 }')
            if [ "$oldest" != "$newest" ]; then
              size=$((size + $(zfs send -nvPw -I "$oldest" "$newest" | awk '$1 == "size" { print $2 }')))
            fi
          fi
          total=$((total + size))
        done
        echo "$total"
      }
      estimate_total > "$progress.total" || rm -f "$progress.total"

      echo "replicating storage -> $pool/storage (raw incremental sends)"
      syncoid \
        --recursive \
        --no-sync-snap \
        --create-bookmark \
        --sendoptions=w \
        --no-privilege-elevation \
        storage "$pool/storage"

      echo "scrubbing $pool"
      echo check > "$progress.phase"
      zpool scrub -w "$pool"
      status=$(zpool status "$pool")
      echo "$status"
      # zpool status exits 0 even when it lists damage; check the result.
      if ! grep -q 'scrub repaired .* with 0 errors' <<<"$status" ||
        ! grep -q 'errors: No known data errors' <<<"$status"; then
        echo "scrub of $pool found errors; not marking this copy good" >&2
        false
      fi

      zpool export "$pool"
      echo "offsite backup to $pool complete; the disk can be removed"
      date +%s > "/var/lib/offsite-backup/$pool.last" # shown by front-panel.nix
      rm -f "$progress".*
      notify "$pool backup done" white_check_mark "Safe to unplug."
      systemctl start --no-block front-panel-status.service || true
      led locate 1
    '';
  };
in
{
  services.udev.extraRules = ''
    ACTION=="add", ENV{ID_FS_TYPE}=="zfs_member", ENV{ID_FS_LABEL}=="backup-?", TAG+="systemd", ENV{SYSTEMD_WANTS}+="offsite-backup@$env{ID_FS_LABEL}.service"
  '';

  systemd.services."offsite-backup@" = {
    description = "Replicate the storage pool to offsite disk %i";
    # Don't start before the source pool is imported and the key is loaded.
    after = [ "zfs-import-storage.service" ];
    requires = [ "zfs-import-storage.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${offsite-backup}/bin/offsite-backup %i";
      StateDirectory = "offsite-backup";
      Nice = 10;
      IOSchedulingClass = "idle";
    };
  };
}
