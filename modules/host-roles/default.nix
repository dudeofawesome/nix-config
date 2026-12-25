{ os, lib, ... }:
{
  imports = [
    ./server.nix
    ../defaults/containers/k8s/user-utils.nix
    ./graphical.${os}.nix
  ]
  ++ lib.optionals (os == "linux") [
    ./server.linux.nix
    ./vm.linux.nix
  ];
}
