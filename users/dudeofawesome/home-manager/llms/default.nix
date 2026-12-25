{
  lib,
  inputs,
  pkgs,
  pkgs-unstable,
  config,
  osConfig,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  sops.secrets = lib.mkIf (osConfig.host.roles.dev) {
    "users/dudeofawesome/orleans_inference/api_token" = { };
  };

  home.packages = lib.flatten [
    (lib.optionals (with osConfig.host.roles; graphical && (!gaming || dev)) [ agents.hermes-desktop ])
  ];

  programs = lib.mkIf (osConfig.host.roles.dev) {
    mcp = {
      enable = osConfig.host.roles.graphical;
      servers = {
        kubernetes.command = lib.getExe pkgs.kubernetes-mcp-server;
        # github
        github = {
          enabled = false;
          url = "https://api.githubcopilot.com/mcp/";
        };
        home-assistant.url = "https://hass.red.orleans.io/api/webhook/mcp_f0208a05227de9be37bc6ba10a4472c1";
        trek = {
          enabled = false;
          url = "https://trek.orleans.io/mcp";
        };
        solidcraft = lib.mkIf isDarwin {
          enabled = false;
          command = lib.getExe' pkgs.solidcraft "solidcraft-cli";
          args = [ "mcp" ];
        };
      };
    };

    claude-code = {
      context = ./user-memory.md;
      skills = {
        grill-me = ./skills/grill-me.md;
      };
    };

    codex = {
      enable = osConfig.host.roles.dev;

      # Select with: codex --profile orleans --model <served-model-id>
      profiles.orleans = {
        model_provider = "orleans";
        web_search = "disabled";

        model_providers.orleans = {
          name = "Orleans inference";
          base_url = "https://inference.orleans.io/v1";
          wire_api = "responses";
          supports_websockets = false;
          auth = {
            command = lib.getExe' pkgs.coreutils "cat";
            args = [ config.sops.secrets."users/dudeofawesome/orleans_inference/api_token".path ];
          };
        };
      };

      context = ''
        ${builtins.readFile ./user-memory.md}
        ${builtins.readFile ./user-memory.codex.md}
      '';

      skills = {
        grill-me = ./skills/grill-me.md;
      };
    };

    opencode = {
      enable = osConfig.host.roles.dev;

      context = ''
        ${builtins.readFile ./user-memory.md}
        ${builtins.readFile ./user-memory.codex.md}
      '';

      skills = {
        grill-me = ./skills/grill-me.md;
      };

      settings = {
        model = "openai/gpt-6.3-astra-fast#medium";
      };
    };
  };
}
