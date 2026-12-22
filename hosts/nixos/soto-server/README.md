# soto-server

Josh's home server: family photos, media, Time Machine target. The only place
the photos live, hence the redundancy below.

## Hardware

- System: Dell PowerEdge T430, Xeon E5-2630 v3, 32 GB RAM, two 750 W PSUs
- Boot: Micron 7300 PRO 1.92 TB NVMe (PCIe slot 4)
- Storage: PERC H730 (passthrough disks) with 6× 14 TB WD drives, five bays used
- Out-of-band: iDRAC 8 at 10.0.1.9, serial console on COM2/ttyS1, see [AGENTS.md](AGENTS.md)

## Disks

| Bay | Role                                            |
| --- | ----------------------------------------------- |
| 0–2 | ZFS 3-way mirror `storage` (encrypted)          |
| 3–7 | empty (blanks)                                   |

The cold spare is on the shelf. Which serial is where, and which WD enclosure
each disk came from:

| Serial   | Role                 | Enclosure |
| -------- | -------------------- | --------- |
| Z2HGS6JT | mirror, bay 0        | easystore |
| Z2HK5GJT | mirror, bay 1        | easystore |
| 9MGG9K1K | mirror, bay 2        | Elements  |
| 9MGG29RK | cold spare (shelf)   | Elements  |
| 9MGHW68U | offsite backup A     | Elements  |
| 9MGHVVGU | offsite backup B     | Elements  |

The NVMe holds the ESP, a 240 GB encrypted bcachefs root and, in the remaining
space, an L2ARC for the pool. A 240 GB SATA SSD in bay 3 holds a second ESP
(`/boot2`) and the root's second copy, so either one boots the server alone.
Layout and rationale: [disko.nix](disko.nix).

The pool's root dataset is mounted at `/storage`, owned by josh: make folders
there freely, they are snapshotted and replicated with everything else. Only
things that need their own properties are separate datasets: `photos` and
`media` (compression off, the files already are) and, under `backups`,
`timemachine` (the Mac's Time Machine share, owned by the Time Machine user)
and `soto-ssd` (root-owned restic repository). Ownership is set once by disko
at installation; a dataset added by hand needs its own `chown`.

## Boot

The root filesystem asks for its passphrase once in the initrd. Type it on the
console (iDRAC virtual console or `scripts/ipmi.sh soto-server sol activate`),
or `ssh -p 222 root@10.0.1.10` and type it there. The ZFS pool then unlocks
itself from the same secret. The passphrase is in 1Password ("soto-server disk
encryption").

## Backups

- Hourly ZFS snapshots of `storage` (`services.zfs-snapshots`, 48 h / 30 d / 12 m / 2 y).
- Hourly restic backup of the SSD's state (`/var/lib`, `/home`, `/etc/ssh`) into
  `storage/backups/soto-ssd`, taken from read-only bcachefs snapshots:
  [ssd-state-backup.nix](ssd-state-backup.nix).
- Offsite disks `backup-a` / `backup-b` stay in their WD Elements enclosures:
  plug one into a USB 3 port and check the run with
  `systemctl status offsite-backup@backup-a` (or `@backup-b`): `activating`
  while it replicates and scrubs, `inactive (dead) since <time>` once this
  run has exported the disk, `failed` if it failed. Unplug only when the
  "since" time is after you plugged it in. Don't go by an old
  "complete" line in `journalctl`: it keeps earlier runs. The first fill of
  2.6 TB took about 5 h plus a 4 h scrub; later runs send only the changes,
  plus the scrub. They also work in a bay. Creating a new offsite disk (over
  USB only) is documented in [offsite-backup.nix](offsite-backup.nix).

## Maintenance

- The front-panel LCD (14 characters) shows days since each offsite disk's
  last completed backup and how full the pool is (`A3d B12d 21%`); while a
  disk refreshes, its progress (`B copy 45%`, then `B check 45%`; the copy
  percentage is an estimate and may end near 90%):
  [front-panel.nix](front-panel.nix).
- Phone alerts go through ntfy.sh (topic in sops, `ntfy_topic`): disk faults,
  a degraded pool, scrub errors, and each offsite run's result:
  [alerts.nix](alerts.nix).
- **Replace a failed mirror member**: `zpool replace storage <old-id> /dev/disk/by-id/<new-id>`.
- **Replace a failed root device** (NVMe or SSD): the server keeps running and
  boots from the other one. Partition the new device like the old (ESP +
  bcachefs), `bcachefs device add / /dev/disk/by-id/<new>-part2`, then
  `bcachefs device remove` the dead member; bcachefs copies the data back to
  two copies by itself (`bcachefs fs usage /` shows "Pending reconcile").
  Update the device path in disko.nix, and for a new ESP create its UEFI entry
  with `efibootmgr`.
- **Samba**: josh's password comes from sops (`samba_password_josh`) and is
  applied at every activation; the Time Machine share is `/storage/backups/timemachine`.

## Initial installation

[`docs/install.md`](./docs/install.md)
