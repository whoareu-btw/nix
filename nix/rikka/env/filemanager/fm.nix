{ pkgs, ... }:

{
  services = {
    gvfs.enable = true;
    tumbler.enable = true;
  };

  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin 
      xarchiver
    ];
  };

  nixpkgs.overlays = [
  (self: super: {
    thunar-archive-plugin = super.thunar-archive-plugin.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        mkdir -p $out/libexec/thunar-archive-plugin
        cp ${super.xarchiver}/libexec/thunar-archive-plugin/* $out/libexec/thunar-archive-plugin/
      '';
      });
    })
  ];

  environment.systemPackages = with pkgs; [
    #pcmanfm-qt
    udiskie xarchiver
    zip unzip p7zip unrar-free 
  ];
}
