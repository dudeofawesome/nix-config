# soto-server

Josh Gibbs's home server. NixOS on a Dell PowerEdge T430.

## Hardware

| Part          | Model                                           |
| ------------- | ----------------------------------------------- |
| Chassis       | PowerEdge T430 (5U)                             |
| Motherboard   | Dell 0975F3                                     |
| CPU           | Intel Xeon E5-2630 v3                           |
| RAM           | 2× Hynix 16GB 2Rx4 PC4-2133P (HMA42GR7MFR4N-TF) |
| PSU           | 2× 750W (0V1YJ6A00)                             |
| SAS backplane | Dell BP13G+, 8 bays                             |

## Talking to it (out-of-band)

Managed through the iDRAC 8, not the host OS. The graphical Virtual Console can't be driven programmatically — use these instead:

- **Power, sensors, serial console** — [../../../scripts/ipmi.sh](../../../scripts/ipmi.sh):
  `./scripts/ipmi.sh soto-server chassis power status` · `… power cycle` · `… sol activate`
- **Power, boot override, virtual media** — [../../../scripts/redfish.sh](../../../scripts/redfish.sh):
  `./scripts/redfish.sh soto-server /redfish/v1/Managers/iDRAC.Embedded.1/VirtualMedia/CD`

The OS boot/login is on serial (`console=ttyS1`), reachable with `ipmi.sh soto-server sol activate`. Run either script with no args for full usage.

- After the initrd passphrase, the video console goes dark: stage 2 prints only to ttyS1. Not a hang; check port 22 or the serial console (`ssh root@soto-idrac`, then `console com2`).
- 1Password: both scripts need `op` signed in via the 1Password app's CLI integration. SSH uses the 1Password agent, which stops signing when the app auto-locks. On either failure, stop and ask Josh to unlock.
- iDRAC TLS cert is signed by a private CA; key `soto-ca.key` is attached to the "Soto Server iDRAC" 1Password item. Replacing it: CSR generated on the iDRAC, signed with that key (uploads with a private key are rejected).

## Disks and bays

- PERC H730 in passthrough: a disk's SCSI target id = its bay. Bay LEDs: `/sys/class/enclosure/*/<bay>/{locate,fault}` (locate = status LED blinks green, fault = blinks amber; no blue LED). The backplane can't power a bay off.
- `smartctl` isn't installed: `nix shell nixpkgs#smartmontools -c smartctl …`.
- Verifying an offsite disk: import read-only, compare each dataset's newest snapshot `guid` and `logicalreferenced` with `storage`. No key needed. Near-empty datasets differ by ~2 KB; that's expected.

## Rules

- Never add, move or delete files under `/storage` unless asked. Report differences only.

## Open items

- No disk-failure alerting: a degraded pool goes unnoticed.
- Front-panel LCD status (iDRAC user string): backup age and progress.
- Second root SSD (240 GB) for the bcachefs mirror; see `disko.nix`.
- PR #100: failure-handler fix (0722eb7) not yet applied on the host; CI red from `main`'s duplicate `programs.steam.package`.
