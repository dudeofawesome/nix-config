# Phone alerts through ntfy.sh (iOS/Android app, subscribed to the topic).
# The topic name works like a password, so it lives in sops; zed.rc is
# sourced by every ZED script, which reads the file at alert time. ZED
# alerts on faulted or removed disks, a degraded pool and scrub/resilver
# errors; offsite-backup.nix uses the same topic.
{ config, ... }:
{
  sops.secrets."hosts/nixos/soto-server/ntfy_topic".sopsFile = ./secrets.yaml;

  services.zfs.zed.settings = {
    ZED_NTFY_URL = "https://ntfy.sh";
    ZED_NTFY_TOPIC = "$(cat ${config.sops.secrets."hosts/nixos/soto-server/ntfy_topic".path})";
    # Problems only; no message for every clean scrub.
    ZED_NOTIFY_VERBOSE = false;
  };
}
