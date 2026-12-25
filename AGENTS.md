## Project Overview

Multi-machine, multi-arch, multi-user, multi-OS Nix flake configuration managing NixOS hosts and macOS (nix-darwin) hosts across x86_64 and aarch64 architectures.

## Common Commands

```sh
# Build a specific host configuration (dry-run to validate)
nix build .#nixosConfigurations.<hostname>.config.system.build.toplevel --dry-run
nix build .#darwinConfigurations.<hostname>.config.system.build.toplevel --dry-run

# Apply configuration to local machine
nh os switch .#<hostname>     # NixOS
nh darwin switch .#<hostname>     # macOS

# Deploy to remote machine
./scripts/rsync-switch.sh <hostname>[=user@ip]

# Provision a new NixOS machine
./scripts/nixos-anywhere.sh <hostname> root@<ip>
```

## Architecture

### Configuration Flow

`flake.nix` defines all host configurations. Each host is assembled through [hosts/system.nix](hosts/system.nix), which is the OS-agnostic root that composes modules based on parameters: `hostname`, `arch`, `os`, `owner`, and `users`. Hosts should set `host.roles` in its `default.nix`.

```
flake.nix
  → hosts/{nixos,darwin}/default.nix    # Host registry with per-host parameters
    → hosts/system.nix                  # Assembles modules for a host
      ├── hosts/{nixos,darwin}/<host>/  # Host-specific config + hardware
      ├── modules/host-roles/           # Composable role defaults
      ├── modules/presets/os/base/      # Universal base packages
      ├── modules/defaults/             # Always-applied modules
      ├── users/<owner>/os/             # Owner's OS-level config
      └── modules/host-home-manager.nix # Home Manager integration
        ├── modules/configurable/home-manager/  # Optional HM modules
        └── users/<name>/home-manager/          # Per-user HM config
```

### Module Categories

- **`modules/host-roles/`** - OS defaults gated by `config.host.roles`. Select imports by OS and use `lib.mkIf` for role-dependent configuration
- **`modules/defaults/`** - Module defaults that can be imported where wanted. Split into `os/` and `home-manager/` subdirectories
- **`modules/configurable/`** - Optional modules users can enable. Split into `os/` and `home-manager/` subdirectories
- **`modules/presets/`** - Pre-built module combinations (e.g., `base/`, `doa-cluster/`, `paciolan/`)

### Key Patterns

- **Conditional imports**: `doa-lib.try-import` (from [lib/](lib/)) loads a file only if it exists, returning `{}` otherwise. Used extensively for optional OS-specific files like `./module.${os}.nix`
- **Username mapping**: `usersModule.filterMap` in [users/default.nix](users/default.nix) supports renaming users per-host (e.g., `{ dudeofawesome = "lorleans"; }`) while preserving `original_name`
- **Three nixpkgs channels**: `nixpkgs-linux-stable`, `nixpkgs-darwin-stable`, `nixpkgs-unstable`. Modules can selectively use `pkgs-unstable` for specific packages
- **SOPS secrets**: Encrypted with age keys. Per-user keys in `users/<name>/secrets.yaml`, per-host keys in `hosts/<os>/<host>/secrets.yaml`. Key configuration in [.sops.yaml](.sops.yaml)

## Code Style

- Nix files are formatted with `nix fmt <file>`
- Other files use Prettier
- before nix evaluation, newly created files must be staged with git

## Hosts

Named hosts are usually available over SSH

## Rules

Do not attempt to apply changes to running hosts without explicit permission
