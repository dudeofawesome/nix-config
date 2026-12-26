{
  inputs,
  config,
  owner,
  pkgs-unstable,
  ...
}:
{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
    ../../../modules/defaults/fs/bcachefs.nix
    ../../../modules/defaults/secure-boot.nix
    ../../../modules/defaults/nvidia.nix
    ../../../modules/defaults/tailscale.nix
    ../../../modules/defaults/tang.nix
    ../../../modules/presets/os/doa-cluster
    ./clevis.nix
    ./k3s-gpu.nix
    ./gpu-unlock.nix
  ];

  host.roles.server = true;

  # Retain the repository deploy credential during the service migration.
  # Enroll kings-canyon as a recipient before installing (see README).
  sops.secrets."hosts/nixos/kings-canyon/ssh-keys/dudeofawesome_nix-config/private" = {
    sopsFile = ./secrets.yaml;
    path = "/home/${owner}/.ssh/github_dudeofawesome_nix-config_ed25519";
    inherit owner;
    mode = "0400";
  };

  # IPMI out-of-band management credentials, used by scripts/ipmi.sh and
  # scripts/redfish.sh.
  hardware.bmc.onePassword = {
    account = "orleans.1password.com";
    item = "trmkkigsfelejx4oftj2am4xqm";
  };

  networking = {
    hostId = "f5764075"; # head -c 8 /etc/machine-id
    firewall.enable = false;

    # Keep networkd running after initrd so timesyncd sees current link state.
    useNetworkd = true;
    useDHCP = true;
  };

  systemd.network = {
    # Flannel and Tailscale own routes and policy rules outside networkd.
    config.networkConfig = {
      ManageForeignRoutes = false;
      ManageForeignRoutingPolicyRules = false;
    };

    # A disconnected secondary NIC must not hold up network-online.target.
    wait-online.anyInterface = true;

    networks = {
      # Extend NixOS's physical-Ethernet DHCP rule, excluding virtual links.
      "99-ethernet-default-dhcp" = {
        linkConfig.RequiredForOnline = "routable";
      };
    };
  };

  # Run ARM64 Linux build tools through QEMU user-mode emulation.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # Use unstable's newer NVIDIA driver, built against this host's kernel.
  hardware.nvidia.package =
    (pkgs-unstable.linuxPackagesFor config.boot.kernelPackages.kernel).nvidiaPackages.latest;

  nix.settings = {
    max-jobs = 6;
    cores = 4;
  };

  nix.sshServe = {
    enable = true;
    protocol = "ssh-ng";
    trusted = true;
    keys = [
      # crater-lake's SSH host key, available to its Nix daemon without an agent.
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPJGtkyoFwnxTApt260sBF9g/50KynGeLHbTDz3KyVyV"
      # capitol-reef's SSH host key.
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBdklCZR1fmPqxdCpV6CUZm+WtwI0pqOn1zeMWwJKGGb"
    ];
  };

  services = {
    # Keep using dnsmasq with networkd. Our k3s is configured for dnsmasq for now.
    resolved.enable = false;

    # Allow more workloads on this host while leaving IP headroom in its /24 pod CIDR.
    k3s.extraFlags = [ "--kubelet-arg=max-pods=200" ];

    iperf3 = {
      enable = true;
      # TODO: consider adding auth
      openFirewall = true;
    };

    tang.ipAddressAllow = [
      "10.0.0.0/20"
      "10.230.0.0/24"
    ];

    games-on-whales.wolf = {
      enable = true;
      openFirewall = true;
      sharedSteamLibrary.enable = true;
      # RTX 3090; resolve the PCI path at startup rather than pin renderD numbering.
      steamRenderNode = "/dev/dri/by-path/pci-0000:82:00.0-render";
      gale.profiles = [
        "dudeofawesome"
        "lauren"
        "edgar"
      ];
      # Avoid CUDA context crashes on subsequent client connections.
      # https://github.com/games-on-whales/wolf/issues/501
      environment.WOLF_USE_ZERO_COPY = "FALSE";
    };

    scrutiny.collector = {
      enable = true;
      api-endpoint-secret = config.sops.templates."scrutiny-endpoint".path;
      settings = {
        host.id = config.networking.hostName;
        devices = [ { device = config.disko.devices.disk.primary.device; } ];
      };
    };
  };

  # Initial installation release; retain this across future upgrades.
  system.stateVersion = "26.05";
}
