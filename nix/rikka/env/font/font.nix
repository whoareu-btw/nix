{ pkgs, ... }:

{
  fonts.packages = with pkgs; [
    monocraft
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    maple-mono.NF
    nerd-fonts.iosevka
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono
  ];
}
