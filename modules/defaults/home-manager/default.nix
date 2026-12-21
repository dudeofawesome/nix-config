{
  os,
  doa-lib,
  ...
}:
{
  imports = [
    (doa-lib.try-import ./default.${os}.nix)

    ./editors.nix
    ./miscellaneous.nix
    ./git.nix
    ./nix
    ./nh.nix
    ./podman.nix
    ./shells.nix
    ./sops.nix
    ./tmux
  ];

  programs = {
    ssh.enableDefaultConfig = false; # hides deprecation warning
  };

  manual.manpages.enable = false;
}
