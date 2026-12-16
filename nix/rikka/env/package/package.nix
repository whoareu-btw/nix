{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    ffmpeg-full
    exfatprogs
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
    adwaita-icon-theme
    baobab
    gnome-disk-utility
  ];
}
