{
  inputs,
  lib,
  pkgs,
  machine-class,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = lib.optionals (machine-class == "pc") [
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

    # rules = {
    #   nix = /* python */ ''
    #     prefix_rule(pattern = ["nix", "fmt"], decision = "allow")
    #     prefix_rule(pattern = ["nix", "build"], decision = "allow")
    #     prefix_rule(pattern = ["nix", "eval"], decision = "allow")
    #     prefix_rule(pattern = ["nix", "flake"], decision = "allow")
    #     prefix_rule(pattern = ["nix", "flake", "update"], decision = "prompt")
    #     prefix_rule(pattern = ["nix-prefetch-url"], decision = "allow")
    #   '';
    #   kubernetes = /* python */ ''
    #     def devenv_rule (pattern, **kwargs):
    #       prefix_rule(pattern, **kwargs)
    #       prefix_rule(
    #         pattern = ["devenv", "shell", "--quiet", "--"] + pattern,
    #         **kwargs,
    #       )

    #     # allow
    #     devenv_rule(pattern = ["kubectl", "get"], decision = "allow")
    #     devenv_rule(pattern = ["kubectl", "get", ["secret", "secrets"]], decision = "prompt")
    #     devenv_rule(pattern = ["kubectl", "describe"], decision = "allow")
    #     devenv_rule(pattern = ["kubectl", "describe", ["secret", "secrets"]], decision = "prompt")
    #     devenv_rule(pattern = ["kubectl", "logs"], decision = "allow")

    #     devenv_rule(pattern = ["flux", "get"], decision = "allow")
    #     devenv_rule(pattern = ["flux", "build"], decision = "allow")

    #     devenv_rule(pattern = ["helm", "template"], decision = "allow")

    #     devenv_rule(pattern = ["kustomize", "build"], decision = "allow")

    #     # forbid
    #     devenv_rule(
    #       pattern = ["kubectl", ["delete", "drain", "uninstall"]],
    #       decision = "forbidden",
    #       justification = "Destructive cluster operations are forbidden as they run against GitOps. Ask the user to run this manually if truly required."
    #     )
    #   '';
    # };

    settings = {
      lsp = true;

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
