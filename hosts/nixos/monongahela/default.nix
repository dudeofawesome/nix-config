{ lib, config, ... }:
{
  imports = [
    ../../../modules/defaults/tailscale.nix
    # manually pull in lauren's OS settings
    ((import ../../../users/lauren).os.linux)
  ];

  host.roles = {
    graphical = true;
    dev = true;
  };

  sops.secrets."hosts/nixos/monongahela/ssh-keys/dudeofawesome_nix-config/private" = {
    sopsFile = ./secrets.yaml;
    path = "/home/dudeofawesome/.ssh/github_dudeofawesome_nix-config_ed25519";
  };

  # fix trackpad latency
  boot.kernelParams = [ "psmouse.synaptics_intertouch=1" ];

  networking = {
    hostId = "ab94e121"; # head -c 8 /etc/machine-id
    firewall.enable = true;
    networkmanager.enable = true;
  };

  security.tpm2.enable = true;

  # services.scrutiny.collector = {
  #   enable = true;
  #   # user = "root";
  #   # group = "root";
  #   settings = {
  #     version = 1;
  #     api.endpoint = "http://scrutiny.scrutiny.svc.cluster.local";
  #     host.id = config.networking.hostName;
  #     devices = [
  #       {
  #         device = "/dev/sda";
  #         type = "sat";
  #       }
  #     ];
  #   };
  # };

  # Use the external Elan USB reader; the built-in `spi-SYNA8003:00` is unsupported.
  services.fprintd.enable = true;

  home-manager.users.dudeofawesome = {
    programs = {
      codex.enable = lib.mkForce false;
      vscode.enable = lib.mkForce false;
    };
  };
}
