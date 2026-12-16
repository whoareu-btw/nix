{ pkgs, lib, ... }:

let
  chicago5 = "${pkgs.chicago95.src}/Extras/Chicago95_qt.conf";

  # Same file with an Accent color (= Highlight) appended for Qt 6.6+
  chicago6 = pkgs.runCommand "Chicago95_qt6.conf" { } ''
    awk -F', *' '
      /_colors=/ && NF == 20 { $0 = $0 ", " $13 }
      { print }
    ' ${chicago5} > $out
  '';

  font = { name = "JetBrainsMono NF"; size = 14; };
  qtFont = "\"${font.name},${toString font.size}\"";

  mkQtct = colors: {
    Appearance = {
      style = "Windows";
      custom_palette = true;
      color_scheme_path = "${colors}";
      standard_dialogs = "default";
      icon_theme = "Chicago95";
    };
    Fonts = { general = qtFont; fixed = qtFont; };
  };
in
{
  imports = [
    ./fcitx.nix
    ./win95/default.nix
  ];

  systemd.user.services.fcitx5-daemon = {
    Install.WantedBy = lib.mkForce [];
	};

  home = {
    username = "haru";
    homeDirectory = "/home/haru";
    stateVersion = "26.11";

    packages = with pkgs; [
      chicago95
      libsForQt5.qt5ct
      kdePackages.qt6ct
    ];
  };

  gtk = {
    enable = true;
    theme = {
      name = "Chicago95";
    };

    font = {
      name = "JetBrainsMono NF";
      size = 14;
    };

    iconTheme = {
      name = "Chicago95";
    };
  };

  qt = {
    enable = true;
    platformTheme.name = "qtct";
    qt5ctSettings = mkQtct chicago5;
    qt6ctSettings = mkQtct chicago6;
  };

  xdg.configFile."kdeglobals" = {
    force = true;
    text = ''
      [Icons]
      Theme=Chicago95
    '';
  };
}
