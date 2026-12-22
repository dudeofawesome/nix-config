# Disk layout for soto-server.
#
#   NVMe (Micron 7300 1.92 TB, disk "primary")
#     ESP 1 GB            /boot
#     bcachefs 240 GB     encrypted root, member 1 of 2 (replicas=2)
#     zfs (rest)          L2ARC read cache for the `storage` pool (disposable)
#
#   Inland 240 GB SATA SSD (disk "secondary", bay 3)
#     ESP 1 GB            /boot2, a copy of /boot kept by default.nix
#     bcachefs (rest)     encrypted root, member 2 of 2
#   Either device boots and mounts the root alone (`degraded`); both ESPs are
#   nofail so a dead one doesn't stop the boot. The SSD (223 GiB) sets the
#   usable size, so growing the NVMe's root partition only pays off once the
#   SSD is replaced by a bigger one.
#
#   3x 14 TB HDD behind the PERC H730 (bays 0-2, passthrough disks)
#     ZFS 3-way mirror `storage`, natively encrypted with the same passphrase as
#     the root filesystem. The offsite backup disks (offsite-backup.nix)
#     connect over USB in their enclosures, and the cold spare lives on the
#     shelf. Replacing a failed
#     member: swap the disk, `zpool replace`, then update its path below (only
#     disko uses these paths; ZFS finds members by their own labels).
#     The pool's root dataset is mounted at /storage and owned by josh, so
#     folders can be made there directly; only things that need their own
#     properties are separate datasets. Ownership is set once, at
#     installation (zfs_owner_hook.nix), because it lives in the dataset.
#
# The passphrase file path below is where scripts/nixos-anywhere.sh places the
# `fde_password` secret during installation, and where sops-nix places it on the
# running system, so the same path works for formatting and for key loading at boot.
{ config, lib, ... }:
let
  # Literal rather than `config.sops.secrets.<name>.path`: the initrd SSH module
  # gates on disko's bcachefs passwordFile, and sops' option set includes that
  # module's definitions, so referencing the option here would recurse. This is
  # sops-nix's default path for the secret declared below.
  passwordFile = "/run/secrets/hosts/nixos/soto-server/fde_password";

  esp = import ../../../modules/defaults/disko/esp.nix;
  root = import ../../../modules/defaults/disko/root.nix {
    inherit lib passwordFile;
    fs = "bcachefs";
    encrypted = true;
    replicas = 2;
  };
  # Either ESP may be missing when its device has died.
  espMountOptions = [
    "nofail"
    "x-systemd.device-timeout=10s"
  ];
  zfsDisk = import ../../../modules/defaults/disko/zfs_disk.nix;
  ownerHook = import ../../../modules/defaults/disko/zfs_owner_hook.nix;
  rootMountPoint = config.disko.rootMountPoint;
  # josh:users, numeric because the hooks run in the installer. The uid is
  # pinned in default.nix (an allocated one is unknown at evaluation time);
  # `users` rather than josh's primary group because its gid is a NixOS
  # constant, so ownership stays valid across a reinstall.
  josh =
    with config.users.users.josh;
    assert uid != null;
    "${toString uid}:${toString gid}";
  dataset =
    name:
    {
      owner ? null,
      compression ? true,
      extraOptions ? { },
    }:
    (import ../../../modules/defaults/disko/zfs_dataset.nix {
      inherit
        lib
        owner
        compression
        rootMountPoint
        extraOptions
        ;
      name = "storage/${name}";
      mountpoint = "/storage/${name}";
    })
    // {
      mountpoint = "/storage/${name}";
    };
in
{
  sops.secrets."hosts/nixos/soto-server/fde_password" = {
    sopsFile = ./secrets.yaml;
  };

  disko.devices = {
    disk = {
      primary = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-Micron_7300_MTFDHBE1T9TDF_20492BD7DC2D";
        content = {
          type = "gpt";
          partitions = {
            ESP = esp // {
              priority = 1;
              content = esp.content // {
                mountOptions = espMountOptions;
              };
            };
            root = root.partition.root // {
              priority = 2;
              size = "240G";
            };
            # The rest of the NVMe joins the `storage` pool as its L2ARC read
            # cache (`cache = [ "primary" ]` in the topology below). Nothing is
            # lost if it dies; the pool just gets slower.
            zfs = {
              priority = 3;
              size = "100%";
              content = {
                type = "zfs";
                pool = "storage";
              };
            };
          };
        };
      };

      secondary = {
        type = "disk";
        device = "/dev/disk/by-id/ata-SATA_SSD_21090624015787";
        content = {
          type = "gpt";
          partitions = {
            ESP = esp // {
              label = "ESP2";
              priority = 1;
              content = esp.content // {
                mountpoint = "/boot2";
                mountOptions = espMountOptions;
              };
            };
            root = {
              priority = 2;
              size = "100%";
              content = {
                type = "bcachefs";
                filesystem = "root";
                label = "ssd";
              };
            };
          };
        };
      };

      hdd0 = zfsDisk { device = "/dev/disk/by-id/ata-WDC_WD140EMFZ-11A0WA0_Z2HGS6JT"; };
      hdd1 = zfsDisk { device = "/dev/disk/by-id/ata-WDC_WD140EMFZ-11A0WA0_Z2HK5GJT"; };
      hdd2 = zfsDisk { device = "/dev/disk/by-id/ata-WDC_WD140EDFZ-11A0VA0_9MGG9K1K"; };
    };

    bcachefs_filesystems = root.bcachefs_filesystems;

    zpool.storage = {
      type = "zpool";
      mode.topology = {
        type = "topology";
        vdev = [
          {
            mode = "mirror";
            members = [
              "hdd0"
              "hdd1"
              "hdd2"
            ];
          }
        ];
        # L2ARC on the NVMe. Losing it loses nothing.
        cache = [ "primary" ];
      };
      options = {
        ashift = "12";
        autotrim = "on";
      };
      mountpoint = "/storage";
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        xattr = "sa";
        acltype = "posixacl";
        dnodesize = "auto";
        normalization = "formD";
        encryption = "aes-256-gcm";
        keyformat = "passphrase";
        keylocation = "file://${passwordFile}";
        "com.sun:auto-snapshot" = "false";
      };
      datasets = {
        # The root dataset itself (disko's name for it), mounted at /storage.
        "__root".postMountHook = ownerHook {
          owner = josh;
          mountpoint = "/storage";
          inherit rootMountPoint;
        };
        # Photos and video are already compressed; don't spend CPU on them.
        photos = dataset "photos" {
          owner = josh;
          compression = false;
        };
        media = dataset "media" {
          owner = josh;
          compression = false;
        };
        # Backups of other machines and of this one's SSD, root-owned.
        # Nothing here is ever executed, and dedup is explicitly off so it
        # cannot be inherited by accident if it is ever enabled higher up.
        backups = dataset "backups" {
          extraOptions = {
            dedup = "off";
            exec = "off";
            setuid = "off";
            devices = "off";
          };
        };
        # Time Machine share for the Macs; the time-machine module owns it.
        # refquota (not quota: snapshots don't count) is what Time Machine
        # sees as the disk size and thins itself against; without it the
        # share would grow into the whole pool. Sparsebundle bands are 8 MB
        # files written whole, hence the large records.
        "backups/timemachine" = dataset "backups/timemachine" {
          extraOptions = {
            refquota = "2T";
            recordsize = "1M";
          };
        };
        # restic repository (ssd-state-backup.nix).
        "backups/soto-ssd" = dataset "backups/soto-ssd" { };
      };
    };
  };
}
