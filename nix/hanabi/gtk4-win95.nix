{ ... }:

{
  gtk.enable = true;

  # libadwaita's dark scheme would sit underneath these light colors.
  gtk.gtk4.extraConfig.gtk-application-prefer-dark-theme = false;

  # libadwaita also reads the system color scheme. This needs dconf available
  # (programs.dconf.enable).
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-light";

  gtk.gtk4.extraCss = ''
    /* ---- Palette (libadwaita named colors) ---- */
    @define-color window_bg_color #c0c0c0;
    @define-color window_fg_color #000000;
    @define-color view_bg_color #ffffff;
    @define-color view_fg_color #000000;
    @define-color headerbar_bg_color #000080;
    @define-color headerbar_fg_color #ffffff;
    @define-color headerbar_border_color #000080;
    @define-color headerbar_backdrop_color #808080;
    @define-color card_bg_color #c0c0c0;
    @define-color card_fg_color #000000;
    @define-color dialog_bg_color #c0c0c0;
    @define-color dialog_fg_color #000000;
    @define-color popover_bg_color #c0c0c0;
    @define-color popover_fg_color #000000;
    @define-color sidebar_bg_color #c0c0c0;
    @define-color sidebar_fg_color #000000;
    @define-color accent_bg_color #000080;
    @define-color accent_fg_color #ffffff;
    @define-color accent_color #000080;

    /* ---- Square corners everywhere ---- */
    * {
      border-radius: 0;
    }

    /* ---- Title bars ---- */
    headerbar {
      background-image: linear-gradient(to right, #000080, #1084d0);
      color: #ffffff;
      box-shadow: none;
    }

    headerbar:backdrop {
      background-image: linear-gradient(to right, #808080, #b8b8b8);
      color: #c0c0c0;
    }

    /* ---- Buttons: raised bevel, sunken when pressed ---- */
    button {
      background-image: none;
      background-color: #c0c0c0;
      color: #000000;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080, inset 1px 1px #dfdfdf;
      min-height: 22px;
      padding: 2px 10px;
    }

    button:hover {
      background-color: #c8c8c8;
    }

    button:active,
    button:checked {
      border-color: #404040 #ffffff #ffffff #404040;
      box-shadow: inset 1px 1px #808080, inset -1px -1px #dfdfdf;
    }

    button:disabled {
      color: #808080;
    }

    headerbar button {
      color: #000000;
    }

    /* ---- Text fields: sunken ---- */
    entry,
    textview text,
    spinbutton {
      background-color: #ffffff;
      color: #000000;
      border: 2px solid;
      border-color: #808080 #ffffff #ffffff #808080;
      box-shadow: inset 1px 1px #404040;
    }

    /* ---- Lists and trees ---- */
    list,
    listview,
    columnview {
      background-color: #ffffff;
      color: #000000;
    }

    row:selected,
    listview > row:selected,
    columnview row:selected {
      background-color: #000080;
      color: #ffffff;
    }

    /* ---- Sliders (volume controls and similar) ---- */
    scale trough {
      background-color: #808080;
      border: 1px solid;
      border-color: #404040 #ffffff #ffffff #404040;
      min-height: 4px;
      min-width: 4px;
    }

    scale highlight {
      background-color: #000080;
    }

    scale slider {
      background-color: #c0c0c0;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080;
    }

    /* ---- Scrollbars ---- */
    scrollbar slider {
      background-color: #c0c0c0;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      min-width: 14px;
      min-height: 14px;
    }

    scrollbar trough {
      background-color: #dfdfdf;
    }

    /* ---- Popovers and menus ---- */
    popover > contents {
      background-color: #c0c0c0;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: none;
    }
  '';
}
