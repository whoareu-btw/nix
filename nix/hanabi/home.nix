{ pkgs, lib, ... }:

let
  lightBg = "#f4f4f0";
  lightBgHex = lib.removePrefix "#" lightBg;

  chicago5Src = "${pkgs.chicago95.src}/Extras/Chicago95_qt.conf";

  # Replace light content backgrounds (Base, AlternateBase, white ToolTipBase)
  # with lightBg while preserving alpha (#ff...) and keeping navy/text/bevels intact.
  chicago5 = pkgs.runCommand "Chicago95_qt5.conf" { } ''
    awk -v bg="${lightBgHex}" '
      BEGIN { FS = ", *"; OFS = ", " }

      function hex_val(s,   i, d, v) {
        s = tolower(s)
        v = 0
        for (i = 1; i <= length(s); i++) {
          d = index("0123456789abcdef", substr(s, i, 1)) - 1
          if (d < 0) return -1
          v = v * 16 + d
        }
        return v
      }

      function soft_bg(c,   body, alpha, r, g, b) {
        if (c !~ /^#[0-9a-fA-F]+$/) return c
        body = substr(c, 2)
        if (length(body) == 8) {
          alpha = substr(body, 1, 2)
          body = substr(body, 3)
        } else if (length(body) == 6) {
          alpha = ""
        } else {
          return c
        }
        r = hex_val(substr(body, 1, 2))
        g = hex_val(substr(body, 3, 2))
        b = hex_val(substr(body, 5, 2))
        # Only swap pure/near-white (RGB >= 240); keeps #c0c0c0, #dfdfdf, and #ffffdc intact
        if (r >= 240 && g >= 240 && b >= 240) {
          return "#" alpha bg
        }
        return c
      }

      {
        sub(/\r$/, "")
        sub(/[ \t]+$/, "")
      }

      /_colors=/ {
        if (NF >= 10) $10 = soft_bg($10)   # Base
        if (NF >= 17) $17 = soft_bg($17)   # AlternateBase
        if (NF >= 19) $19 = soft_bg($19)   # ToolTipBase (only if white/near-white)
      }

      { print }
    ' ${chicago5Src} > $out
  '';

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
