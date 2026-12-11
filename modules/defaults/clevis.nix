{
  pkgs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    clevis
  ];

  boot = {
    initrd = {
      clevis = {
        enable = true;
      };

      # Clevis 24 needs both commands to unseal a PCR-bound TPM2 envelope.
      systemd.storePaths = [
        "${pkgs.tpm2-tools}/bin/tpm2_startauthsession"
        "${pkgs.tpm2-tools}/bin/tpm2_policypcr"
      ];
    };
  };
}
