{ pkgs, lib, ... }:

{
  imports = [
    ./fcitx.nix
    ./gtk4-win95.nix 
  ];

  systemd.user.services.fcitx5-daemon = {
    Install.WantedBy = lib.mkForce [];
	};

  home = {
    username = "haru";
    homeDirectory = "/home/haru";
    stateVersion = "26.11";
  };

  gtk = {
    enable = true;
    theme = {
      name = "Chicago95";
      package = pkgs.chicago95;
    };

    font = {
      name = "JetBrainsMono NF";
      size = 14;
    };

    iconTheme = {
      name = "Chicago95";
      package = pkgs.chicago95;
    };
  };

  qt = {
    enable = true;
    style.name = "gtk3";
    platformTheme.name = "gtk3";
  };
}
