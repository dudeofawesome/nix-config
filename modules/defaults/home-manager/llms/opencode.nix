{
  inputs,
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = lib.optionals (with osConfig.host.roles; dev && graphical) [
    agents.opencode2-desktop
    (pkgs.linkFarm "opencode-desktop-command" {
      "bin/opencode-desktop" = lib.getExe agents.opencode2-desktop;
    })
  ];

  programs.opencode = {
    # rename bin to opencode2
    package = pkgs.symlinkJoin {
      name = "opencode-${agents.opencode2.version}";
      inherit (agents.opencode2) version;
      paths = [ agents.opencode2 ];
      postBuild = ''
        ln -s opencode2 "$out/bin/opencode"
      '';
      meta = agents.opencode2.meta // {
        mainProgram = "opencode";
      };
    };

    enableMcpIntegration = lib.mkDefault true;

    settings = {
      autoupdate = false;
      update = "disable";

      lsp = true;

      plugins = [
        "opencode-mobile-notifications"
        {
          package = "opencode-auto-approval-plugin";
          options = {
            mode = "on-ask";
            conversation.enabled = true;
            escalate = [
              {
                action = "shell";
                resource = "git commit *";
              }
            ];
          };
        }
      ];

      permission = {
        bash = {
          "*" = "ask";

          "devenv *" = "ask";
          "devenv init" = "allow";
          "devenv search" = "allow";
          "devenv build" = "allow";
          "devenv mcp" = "allow";
          "devenv help" = "allow";
          "devenv shell *" = "ask";

          "nix *" = "ask";
          "nix fmt *" = "allow";
          "nix build *" = "allow";
          "nix eval *" = "allow";
          "nix flake *" = "allow";
          "nix flake update *" = "ask";
          "nix-prefetch-url" = "allow";

          "kubectl *" = "ask";
          "kubectl get *" = "allow";
          "kubectl get secret *" = "deny";
          "kubectl get secrets *" = "deny";
          "kubectl describe *" = "allow";
          "kubectl describe secret *" = "deny";
          "kubectl describe secrets *" = "deny";
          "kubectl logs *" = "allow";

          "flux get *" = "allow";
          "flux build *" = "allow";

          "helm *" = "ask";
          "helm template *" = "allow";

          "kustomize *" = "ask";
          "kustomize build *" = "allow";

          "git *" = "allow";
          "git commit *" = "ask";
        };
      };
    };
  };
}
