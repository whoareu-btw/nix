# nix

All my nix configuration, with flakes and home-manager

## Including
- Ly
- Labwc
- Configured tlp
- Configured tty font
- Configured fcitx via home-manager
- Configured home-manager themes (GTK and Qt)
- And many more

( Hope you enjoy read it :3 )

## System preferences
###### Kernel:
- LTS release
- Enabled list `nix/graphics/old-intel.nix` (for graphics related)
- Enabled and Blocked lists on `nix/rikka/kernel/kernel.nix` (kernel features related)

###### Network:
- Network Manager
- Firewall

###### Bluetooth:
 - Disabled

## Window manager related
###### Basic Packages:
- swaybg
- swayidle
- rofi
- quickshell
- network-manager-applet

###### Functionality packages:
- thunar
- pwvucontrol
- loupe
- xarchiver

## GUI related
###### Bwrap sanboxing for:
- Librewolf
- Helium
- Mpv
- Osu
- Steam
- Obs studio
- Obsidian
- Neovim
- Kdenlive
- xdg-desktop-portal (wlr, gtk, gnome, hyprland)

Custom wayland script that including home-manager inside of it.

## Dev related
###### Compiler / language packages:
- gcc
- nasm
- clang
- rustc
- cargo
- openjdk
- python
- ruby
- lua

###### Lsp packages:
- nixd
- pyright
- clang-tools
- rust-analyzer
- solargraph (ruby lsp)
- lua-language-server
- jdt-language-server
- bash-language-server

###### Virtual machines:
- virt-manager
- qemu

###### Container backend and package:
- podman
- distrobox

NOTE: `rikka` is environment directory and `hanabi` is home-manager directory
