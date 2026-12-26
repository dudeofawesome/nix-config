{ ... }:
{
  homebrew = {
    # Declare Homebrew using Nix-Darwin
    enable = true;
    # caskArgs.no_quarantine = true;
    onActivation = {
      autoUpdate = false; # Auto update packages
      upgrade = false;
      # TODO: switch back to uninstall or zap after homebrew -> nixpkgs migration
      cleanup = "none"; # Uninstall not listed packages and casks
    };
  };
}
