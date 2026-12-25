# My Nix Flake

My multi-machine, multi-arch, multi-user, multi-os Nix config

## Attribution

Inspiration & adaptation for flakes from @BriianPowell.

## Custom package updates

Renovate detects GitHub releases directly from `src = fetchurl` or `src = fetchzip` definitions whose URLs use `https://github.com/OWNER/REPO/releases/download/` and interpolate `version` or `releaseTag`, optionally through `finalAttrs` and with a `v` prefix. Independent matches read `pname`, the tracked assignment, and the source URL, so attributes can be reordered or separated by comments and other assignments. These packages need no Renovate annotation; their `pname` must match the package directory name.

For other sources, put a `# renovate:` annotation immediately before the tracked `version`, `build`, or `releaseTag` assignment. The package's directory name and `depName` must match. Configure release feeds and package rules in [.renovaterc.json5](.renovaterc.json5).

For branch snapshots, annotate `rev` with `datasource=git-refs`, `depName`, `packageName` (the Git URL), `versioning=git`, and `currentValue` (the branch name), in that order. Renovate tracks the commit digest while keeping the branch name in the annotation.

The [package updater](scripts/renovate-update-package.mjs) refreshes hashes with the flake's locked `nix-update`, or runs the package's `writeShellApplication` update script for vendor feeds and branch snapshots. Vendor scripts must select the same release Renovate requested; a mismatch fails the update. Run its tests with `node --test scripts/renovate-update-package.test.mjs`.

The self-hosted runner needs Nix and must allow `node scripts/renovate-update-package.mjs` in `allowedCommands`. Its deployment source is `apps/automation/renovate/job.yaml` in the sibling `doa-cluster-flux` repository.

## How to create a new host

1. Decide on the host operating system. Valid options are `nixos` and `darwin`. In this example we'll use nixos, but if you choose another operating system simply replace `nixos` with your operating system in the following steps.
2. Decide on a host name for your machine. In this example we will name our system **starling-vm**.
3. Create a new folder named `starling-vm` under `hosts/nixos/`
4. Create a `hosts/nixos/starling-vm/default.nix`
    1. Copy the contents from an example machine, and replace `networking.hostId` with your machine's `hostId`
    2. Choose the [host roles](#host-roles) that apply to this machine.
5. SSH into your machine running the nixos installer, generate the hardware config, and copy `/etc/nixos/hardware-configuration.nix` to `hosts/nixos/starling-vm/default.nix`
6. Add your new host to hosts/nixos/default.nix with the appropriate settings
    1. Valid values for `user` are any of ???
    2. Valid values for `owner` are any of the folder names under `users/`
7. Follow instructions in .sops.yaml above `keys.systems`, then:
    1. Add `- *system_starling-vm` under the first set of `creation_rules`
    2. Add `- *system_starling-vm` under your user's creation rules under `# Users`
    3. Add a new path_regex under `# Systems`
    4. Run `find . \( -wholename "*/secrets/*.yaml" -o -name "secrets.yaml" \) -type f -exec sops updatekeys --yes {} \;`
8. Run `nh os switch . --target-host root@10.211.55.9 --build-host root@10.211.55.9 starling-vm` to apply your new configuration to your machine (replace IP address with your machine's address)

### Host roles

Set `host.roles` in `hosts/<os>/<hostname>/default.nix` to describe what the machine is used for. Combine roles as needed:

```nix
host.roles = {
  server = true;
  vm = true;
};
```

See the [available roles](modules/configurable/os/host-roles.nix).

In OS modules, read a role as `config.host.roles.dev`; in Home Manager modules, use `osConfig.host.roles.dev`.

## Fix Garbage Collection on Darwin

Sometimes macOS does not give `nix store gc` permission to perform garbage collection. Follow this process to fix it. [[Github Issue](https://github.com/NixOS/nix/issues/6765#issuecomment-2869233182)]

System Settings > Privacy & Security > Full Disk Access > "+" (bottom left) > "/run/current-system/sw/bin/nix"

## Set up nixos-anywhere

1. Create a secrets.yaml in your host's folder by running `sops hosts/nixos/starling-vm/secrets.yaml`.
2. Paste the contents below in your sops editor.
3. Replace WHATEVER_PASSWORD_YOU_WANT with a secure password, you will not need to remember this.
4. Replace SSH_KEYFILE with an SSH private key, which you can generate and send to your clipboard by running:
5. Remove all `fileSystems`, `swapDevices`, and `nixpkgs.hostPlatform` configurations from hosts/nixos/starling-vm/hardware-configuration.nix

`ssh-keygen -t ed25519 -f /tmp/nix_temporary_ed25519; cat /tmp/nix_temporary_ed25519 | pbcopy; rm /tmp/nix_temporary_ed25519;`

```
WARNING_unencrypted: |
    DO NOT MODIFY THIS FILE DIRECTLY!
    instead, run this command:
    `sops hosts/nixos/badlands-vm/secrets.yaml`
hosts:
    nixos:
        badlands-vm:
            fde_password: WHATEVER_PASSWORD_YOU_WANT
            initrd_ssh_keyfile_content: |
                SSH_KEYFILE
```

6. Make sure you follow step 7 in the section above if your target machine has a different SSH key
7. Run `./scripts/nixos-anywhere.sh starling-vm nixos-anywhere-demo` replacing nixos-anywhere-demo with your machine's SSH information, e.g. root@10.211.55.11
