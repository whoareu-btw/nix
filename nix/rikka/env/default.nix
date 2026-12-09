{ ... }:

{
  imports = [
    ./tty/default.nix
    ./wlm/default.nix
    #./wlde/default.nix
    ./font/default.nix
    ./user/default.nix
    ./shell/default.nix
    ./audio/default.nix
    ./logind/default.nix
    ./flatpak/default.nix
    ./polkit/default.nix
    ./package/default.nix
    ./sanbox-app/default.nix
    ./filemanager/default.nix
  ];
}
