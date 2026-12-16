{ ... }:

{
  gtk.enable = true;

  # libadwaita's dark scheme would sit underneath these light colors.
  gtk.gtk4.extraConfig.gtk-application-prefer-dark-theme = false;

  # libadwaita also reads the system color scheme. This needs dconf available
  # (programs.dconf.enable).
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-light";

  gtk.gtk4.extraCss = ''
    /* ---- Legacy GTK4 named colors ---- */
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
    @define-color sidebar_backdrop_color #c0c0c0;
    @define-color sidebar_border_color #808080;
    @define-color accent_bg_color #000080;
    @define-color accent_fg_color #ffffff;
    @define-color accent_color #000080;

    /* ---- Modern libadwaita (1.6+) CSS custom properties ---- */
    :root {
      --window-bg-color: #c0c0c0;
      --window-fg-color: #000000;
      --view-bg-color: #ffffff;
      --view-fg-color: #000000;
      --headerbar-bg-color: #000080;
      --headerbar-fg-color: #ffffff;
      --headerbar-border-color: #000080;
      --headerbar-backdrop-color: #808080;
      --card-bg-color: #c0c0c0;
      --card-fg-color: #000000;
      --dialog-bg-color: #c0c0c0;
      --dialog-fg-color: #000000;
      --popover-bg-color: #c0c0c0;
      --popover-fg-color: #000000;
      --sidebar-bg-color: #c0c0c0;
      --sidebar-fg-color: #000000;
      --sidebar-backdrop-color: #c0c0c0;
      --sidebar-border-color: #808080;
      --accent-bg-color: #000080;
      --accent-fg-color: #ffffff;
      --accent-color: #000080;
    }

    /* ---- Square corners everywhere ---- */
    * {
      border-radius: 0;
    }

    /* ---- Title bars (exact same height left and right) ---- */
    toolbarview > .top-bar:not(#_):not(#_),
    .top-bar:not(#_):not(#_),
    headerbar:not(#_):not(#_) {
      background-image: linear-gradient(to right, #000080, #1084d0);
      background-color: #000080;
      color: #ffffff;
      border: none;
      box-shadow: none;
      min-height: 40px;
      margin: 0;
    }

    headerbar:not(#_):not(#_) {
      padding: 2px 4px;
    }

    headerbar > windowhandle {
      min-height: 36px;
    }

    headerbar windowtitle,
    headerbar .title {
      margin-top: 0;
      margin-bottom: 0;
      padding-top: 0;
      padding-bottom: 0;
    }

    .sidebar-pane toolbarview > .top-bar:not(#_):not(#_),
    .sidebar-pane .top-bar:not(#_):not(#_),
    .sidebar-pane headerbar:not(#_):not(#_) {
      background-image: none;
      background-color: #000080;
    }

    toolbarview > .top-bar:backdrop:not(#_):not(#_),
    .top-bar:backdrop:not(#_):not(#_),
    headerbar:backdrop:not(#_):not(#_),
    .sidebar-pane headerbar:backdrop:not(#_):not(#_) {
      background-image: linear-gradient(to right, #808080, #b8b8b8);
      background-color: #808080;
      color: #c0c0c0;
    }

    /* ---- Buttons & ToggleButtons ---- */
    button,
    togglebutton {
      background-image: none;
      background-color: #c0c0c0;
      color: #000000;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080, inset 1px 1px #dfdfdf;
      min-height: 20px;
      padding: 2px 8px;
    }

    button:hover,
    togglebutton:hover {
      background-color: #c8c8c8;
    }

    button:active,
    button:checked,
    togglebutton:active,
    togglebutton:checked {
      border-color: #404040 #ffffff #ffffff #404040;
      box-shadow: inset 1px 1px #808080, inset -1px -1px #dfdfdf;
    }

    button:disabled,
    togglebutton:disabled {
      background-color: #c0c0c0;
      color: #808080;
      filter: none;
      opacity: 1;
    }

    /* Uniform raised Win95 buttons inside headerbars */
    headerbar button:not(#_):not(#_),
    headerbar togglebutton:not(#_):not(#_),
    headerbar checkbutton:not(#_):not(#_),
    headerbar menubutton > button:not(#_):not(#_),
    headerbar menubutton > togglebutton:not(#_):not(#_),
    headerbar splitbutton > button:not(#_):not(#_),
    headerbar splitbutton > menubutton > togglebutton:not(#_):not(#_) {
      background-image: none;
      background-color: #c0c0c0;
      color: #000000;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080, inset 1px 1px #dfdfdf;
      min-height: 20px;
      min-width: 20px;
      padding: 2px 6px;
      margin: 0 1px;
      filter: none;
      opacity: 1;
    }

    headerbar button:hover:not(#_):not(#_),
    headerbar togglebutton:hover:not(#_):not(#_) {
      background-color: #c8c8c8;
    }

    headerbar button:active:not(#_):not(#_),
    headerbar button:checked:not(#_):not(#_),
    headerbar togglebutton:active:not(#_):not(#_),
    headerbar togglebutton:checked:not(#_):not(#_) {
      border-color: #404040 #ffffff #ffffff #404040;
      box-shadow: inset 1px 1px #808080, inset -1px -1px #dfdfdf;
    }

    headerbar button:disabled:not(#_):not(#_),
    headerbar togglebutton:disabled:not(#_):not(#_) {
      background-image: none;
      background-color: #c0c0c0;
      color: #808080;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080, inset 1px 1px #dfdfdf;
      filter: none;
      opacity: 1;
    }

    headerbar button:disabled image,
    headerbar togglebutton:disabled image {
      filter: none;
      opacity: 0.55;
    }

    splitbutton {
      background: transparent;
      border: none;
      box-shadow: none;
    }

    /* Square Win95 window controls (-, [], X) */
    windowcontrols > button:not(#_):not(#_) {
      min-width: 18px;
      min-height: 20px;
      padding: 2px 3px;
      margin: 0 1px;
    }

    /* ---- Text fields & Nautilus pathbar: sunken white address bar ---- */
    entry,
    textview text,
    spinbutton,
    headerbar scrolledwindow:not(#_):not(#_) {
      background-image: none;
      background-color: #ffffff;
      color: #000000;
      border: 2px solid;
      border-color: #808080 #ffffff #ffffff #808080;
      box-shadow: inset 1px 1px #404040;
      min-height: 20px;
    }

    /* Match the spacing between -> and Home on the right side before the : button */
    headerbar scrolledwindow:not(#_):not(#_),
    headerbar entry:not(#_):not(#_) {
      margin-right: 11px;
    }

    headerbar scrolledwindow viewport:not(#_):not(#_),
    headerbar scrolledwindow box:not(#_):not(#_) {
      background-image: none;
      background-color: #ffffff;
      color: #000000;
      box-shadow: none;
      border: none;
    }

    headerbar scrolledwindow button:not(#_):not(#_),
    headerbar scrolledwindow togglebutton:not(#_):not(#_) {
      background-image: none;
      background-color: transparent;
      color: #000000;
      border: none;
      box-shadow: none;
      padding: 1px 6px;
      margin: 0;
      min-height: 18px;
    }

    headerbar scrolledwindow button:hover:not(#_):not(#_),
    headerbar scrolledwindow togglebutton:hover:not(#_):not(#_) {
      background-color: #dfdfdf;
    }

    /* ---- Sidebar (solid #c0c0c0 Win95 gray) ---- */
    .sidebar-pane,
    .sidebar-pane scrolledwindow,
    .sidebar-pane viewport,
    .sidebar-pane listview,
    navigation-split-view > widget:first-child listview,
    overlay-split-view > widget:first-child listview,
    listview.navigation-sidebar {
      background-color: #c0c0c0;
      color: #000000;
    }

    .sidebar-pane listview > row,
    listview.navigation-sidebar > row {
      background-color: transparent;
      color: #000000;
      margin: 1px 4px;
      padding: 4px 6px;
    }

    /* ---- Main file views, lists, and trees ---- */
    gridview,
    columnview,
    .view,
    tabview listview {
      background-color: #ffffff;
      color: #000000;
    }

    row:selected,
    listview > row:selected,
    .sidebar-pane listview > row:selected,
    listview.navigation-sidebar > row:selected,
    columnview row:selected,
    gridview > child:selected {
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
