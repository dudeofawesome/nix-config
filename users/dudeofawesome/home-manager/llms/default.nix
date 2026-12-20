{
  lib,
  inputs,
  pkgs,
  pkgs-unstable,
  config,
  machine-class,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  recordPrompt = pkgs.writeShellApplication {
    name = "claude-record-prompt";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      state_dir="''${CLAUDE_STATE_DIR:-$HOME/.claude/state}"
      mkdir -p "$state_dir"
      session_id=$(jq -r '.session_id // "default"' <<<"$(cat)")
      date +%s >"$state_dir/last-prompt-$session_id"
    '';
  };

  notifyIfAway = pkgs.writeShellApplication {
    name = "claude-notify-if-away";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      state_dir="''${CLAUDE_STATE_DIR:-$HOME/.claude/state}"
      threshold="''${CLAUDE_NOTIFY_THRESHOLD:-30}"
      default_message="''${1:-Claude Code needs you}"

      input=$(cat)
      session_id=$(jq -r '.session_id // "default"' <<<"$input")
      message=$(jq -r --arg d "$default_message" '.message // $d' <<<"$input")

      terminals=(
        com.googlecode.iterm2
        com.apple.Terminal
        com.mitchellh.ghostty
        net.kovidgoyal.kitty
        com.github.wez.wezterm
        com.microsoft.VSCode
        com.microsoft.VSCodeInsiders
        com.todesktop.230313mzl4w4u92
        dev.zed.Zed
      )

      frontmost=$(/usr/bin/osascript \
        -e 'tell application "System Events" to get bundle identifier of first process whose frontmost is true' \
        2>/dev/null || true)

      should_notify=1
      if [ -n "$frontmost" ]; then
        for term in "''${terminals[@]}"; do
          if [ "$frontmost" = "$term" ]; then
            should_notify=0
            break
          fi
        done
      else
        stamp_file="$state_dir/last-prompt-$session_id"
        if [ -r "$stamp_file" ]; then
          last=$(cat "$stamp_file")
          now=$(date +%s)
          elapsed=$((now - last))
          if [ "$elapsed" -lt "$threshold" ]; then
            should_notify=0
          fi
        fi
      fi

      if [ "$should_notify" -eq 1 ]; then
        escaped=$(printf '%s' "$message" | sed 's/["\\]/\\&/g')
        /usr/bin/osascript \
          -e "display notification \"$escaped\" with title \"Claude Code\" sound name \"Glass\""
      fi
    '';
  };

  formatBashToolUse = pkgs.writeShellApplication {
    name = "claude-format-bash-tool-use";
    runtimeInputs = [
      pkgs.jq
      pkgs.shfmt
    ];
    text = ''
      input=$(cat)
      command=$(jq -r '.tool_input.command // .input.command // empty' <<<"$input")

      if [ -z "$command" ]; then
        exit 0
      fi

      formatted=$(printf '%s\n' "$command" | shfmt -ln=bash -i 2 -ci 2>/dev/null || printf '%s\n' "$command")
      if [ "$formatted" = "$command" ]; then
        exit 0
      fi

      jq -cn \
        --arg formatted "$formatted" \
        '{
          continue: true,
          hookSpecificOutput: {
            hookEventName: "PreToolUse",
            updatedInput: {
              command: $formatted
            }
          }
        }'
    '';
  };
in
{
  sops.secrets = lib.mkIf (machine-class == "pc") {
    "users/dudeofawesome/orleans_inference/api_token" = { };
  };

  home.packages = [
    agents.hermes-desktop
  ];

  programs = lib.mkIf (machine-class == "pc") {
    mcp = {
      enable = true;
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

      settings.hooks = lib.mkIf isDarwin {
        PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = lib.getExe formatBashToolUse;
              }
            ];
          }
        ];
        UserPromptSubmit = [
          {
            hooks = [
              {
                type = "command";
                command = lib.getExe recordPrompt;
              }
            ];
          }
        ];
        Notification = [
          {
            hooks = [
              {
                type = "command";
                command = "${lib.getExe notifyIfAway} 'Claude Code is waiting for input'";
              }
            ];
          }
        ];
        Stop = [
          {
            hooks = [
              {
                type = "command";
                command = "${lib.getExe notifyIfAway} 'Claude Code finished'";
              }
            ];
          }
        ];
      };
    };

    codex = {
      enable = true;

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
      enable = true;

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
