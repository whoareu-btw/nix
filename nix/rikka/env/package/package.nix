{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    exfatprogs
    gparted-full
    cryptsetup
    pwvucontrol
    networkmanagerapplet
    brightnessctl
    libnotify
    fastfetch
    microfetch
    quickshell
    rofi
    kitty
    btop
    hwinfo
    lshw
    dmidecode
    baobab
    loupe
    gnome-characters
    chicago95
    google-cursor
    adwaita-icon-theme
  ];
}
