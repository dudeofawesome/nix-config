# TODO: https://docs.k3s.io/advanced#nvidia-container-runtime-support
# TODO: create k8s user accounts with certs: https://cloudhero.io/creating-users-for-your-kubernetes-cluster/

{
  pkgs,
  lib,
  config,
  owner,
  ...
}:
let
  # https://github.com/NixOS/nixpkgs/pull/176520
  # k3s = pkgs.k3s.overrideAttrs
  #   (old: rec { buildInputs = old.buildInputs ++ [ pkgs.ipset ]; });
  multi-node =
    config.services.k3s.token != ""
    || config.services.k3s.tokenFile != null
    || config.services.k3s.serverAddr != "";
  server = config.services.k3s.role == "server";
  embedded-etcd-node =
    server && (config.services.k3s.clusterInit || config.services.k3s.serverAddr != "");

  authentication-config = (pkgs.formats.yaml { }).generate "authentication-config.yaml" {
    apiVersion = "apiserver.config.k8s.io/v1";
    kind = "AuthenticationConfiguration";
    jwt = [
      {
        issuer = {
          url = "https://auth.orleans.io/realms/sequoia";
          audiences = [ "kubernetes" ];
        };
        claimMappings = {
          username = {
            claim = "preferred_username";
            prefix = "oidc:";
          };
          groups = {
            claim = "kubernetes_roles";
            prefix = "oidc:kubernetes:";
          };
          uid.claim = "sub";
        };
        userValidationRules = [
          {
            expression = "!user.username.startsWith('system:')";
            message = "username must not use the reserved system: prefix";
          }
          {
            expression = "user.groups.all(group, !group.startsWith('system:'))";
            message = "groups must not use the reserved system: prefix";
          }
        ];
      }
    ];
  };

  k3s-config = {
    container-runtime-endpoint = "/run/containerd/containerd.sock";
  }
  // lib.optionalAttrs server {
    # tls-san = [
    #   "k8s.orleans.io"
    # ];

    disable = [ "traefik" ];
    flannel-backend = if multi-node then "wireguard-native" else "host-gw";
    kube-apiserver-arg = [ "authentication-config=${authentication-config}" ];
  };
in
{
  config = lib.mkIf config.services.k3s.enable {

    environment.systemPackages = with pkgs; [
      crun
      iptables
    ];

    virtualisation.containerd = {
      enable = true;
      settings =
        let
          fullCNIPlugins = pkgs.buildEnv {
            name = "full-cni";
            paths = with pkgs; [
              cni-plugins
              cni-plugin-flannel
            ];
          };
        in
        {
          plugins."io.containerd.grpc.v1.cri" = {
            # TODO: this may or may not be upstreamed already
            cni = {
              bin_dir = "${fullCNIPlugins}/bin";
              conf_dir = "/var/lib/rancher/k3s/agent/etc/cni/net.d/";
            };
          };
        };
    };

    services = {
      tailscale.enable = true;
      k3s = {
        # https://github.com/NixOS/nixpkgs/pull/176520
        # package = k3s;
        role = lib.mkDefault "server";
        # tokenFile = config.sops.
        configPath = pkgs.writers.writeYAML "k3s-config.yaml" k3s-config;

        extraFlags = lib.flatten [
          (lib.optional (
            config.sops.templates ? "k3s-vpn-auth-file"
          ) "--vpn-auth-file=${config.sops.templates.k3s-vpn-auth-file.path}")
        ];
      };

      dnsmasq = {
        enable = true;
        settings = {
          # Avoid dnsmasq -> Tailscale -> dnsmasq forwarding loops.
          no-resolv = true;

          # Use explicit upstreams because Tailscale's system-default fallback
          # points back to dnsmasq on these hosts.
          server = [
            "1.1.1.1"
            "1.0.0.1"

            # use the stable CoreDNS service IP to resolve cluster resources
            "/cluster.local/10.43.0.10"
          ];
        };
      };
    };
    systemd.services.k3s = {
      wants = [
        "containerd.service"
        "network-online.target"
      ];
      after = [ "containerd.service" ];

      path = [
        pkgs.tailscale
      ];
    };

    # Keep the iptables firewall rules, using the nftables compatibility backend
    # supplied by pkgs.iptables, as the k3s package does.
    networking = {
      nftables.enable = false;
      firewall = {
        package = pkgs.iptables;

        allowedTCPPorts = lib.flatten [
          10250 # kubelet metrics and API
          (lib.optional server 6443) # k8s API server
          # required if using a "High Availability Embedded etcd" configuration
          (lib.optionals embedded-etcd-node [
            2379 # etcd clients
            2380 # etcd peers
          ])
        ];

        allowedUDPPorts =
          # Flannel's WireGuard backend on multi-node IPv4 clusters.
          lib.optionals (multi-node) [
            51820
          ];
      };
    };

    boot.kernelParams = lib.mkIf (config.boot.loader.raspberry-pi.enable or false) [
      "cgroup_enable=memory"
      "cgroup_memory=1"
    ];
  };
}
