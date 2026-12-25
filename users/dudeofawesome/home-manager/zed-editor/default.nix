{
  lib,
  pkgs-unstable,
  osConfig,
  ...
}:
{
  programs.zed-editor = {
    enable = osConfig.host.roles.graphical;
    package = pkgs-unstable.zed-editor;

    # enableMcpIntegration = true;

    extensions = [
      "codex-acp"
      "dockerfile"
      "docker-compose"
      "bearded"
      "cspell"
      "d2"
      "env"
      "fish"
      "helm"
      "mermaid"
      "nix"
      "sql"
      "ssh-config"
    ];

    userKeymaps = lib.importJSON ./keymap.json;
    userSettings = lib.importJSON ./zed-settings.json;
  };
}
