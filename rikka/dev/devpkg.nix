{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    git
    tmux
    dnsmasq
    openssl
    distrobox
  ];
}
