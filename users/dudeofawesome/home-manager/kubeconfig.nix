{
  lib,
  config,
  osConfig,
  ...
}:
{
  config = {
    sops.secrets = lib.mkIf osConfig.host.roles.dev {
      "users/dudeofawesome/kubeconfig/users/dudeofawesome/client-certificate-data" = { };
      "users/dudeofawesome/kubeconfig/users/dudeofawesome/client-key-data" = { };

      "users/dudeofawesome/kubeconfig/users/doa-cluster-admin/client-certificate-data" = { };
      "users/dudeofawesome/kubeconfig/users/doa-cluster-admin/client-key-data" = { };

      "users/dudeofawesome/kubeconfig/clusters/doa-cluster/server" = { };
      "users/dudeofawesome/kubeconfig/clusters/doa-cluster/certificate-authority-data" = { };
    };

    programs = {
      kubectl.enable = osConfig.host.roles.dev;
      kubeconfig = {
        enable = osConfig.host.roles.dev;
        users = {
          dudeofawesome.exec = {
            command = "kubectl-oidc_login";
            args = [
              "get-token"
              "--oidc-issuer-url=https://auth.orleans.io/realms/sequoia"
              "--oidc-client-id=kubernetes"
              "--oidc-extra-scope=offline_access"
            ];
          };
          doa-cluster-admin = {
            client-certificate-data =
              config.sops.secrets."users/dudeofawesome/kubeconfig/users/doa-cluster-admin/client-certificate-data".path;
            client-key-data =
              config.sops.secrets."users/dudeofawesome/kubeconfig/users/doa-cluster-admin/client-key-data".path;
          };
        };
        clusters = {
          doa = {
            server = config.sops.secrets."users/dudeofawesome/kubeconfig/clusters/doa-cluster/server".path;
            certificate-authority-data =
              config.sops.secrets."users/dudeofawesome/kubeconfig/clusters/doa-cluster/certificate-authority-data".path;
          };
        };

        contexts = {
          doa = {
            cluster = "doa";
            user = "dudeofawesome";
          };
          doa-admin = {
            cluster = "doa";
            user = "doa-cluster-admin";
          };
        };
      };
    };
  };
}
