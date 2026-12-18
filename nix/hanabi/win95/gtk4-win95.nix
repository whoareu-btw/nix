{ ... }:

let
  lightBg = "#f4f4f0";
in
{
  gtk.enable = true;

  # libadwaita's dark scheme would sit underneath these light colors.
  gtk.gtk4.extraConfig.gtk-application-prefer-dark-theme = false;

  # libadwaita also reads the system color scheme. This needs dconf available
  # (programs.dconf.enable).
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-light";

  # ---- GTK3 / libhandy fix (e.g., gnome-disk-utility / Disks) ----
  gtk.gtk3.extraCss = ''
    /* Warm off-white (${lightBg}) for GTK3 content backgrounds */
    @define-color theme_base_color ${lightBg};
    @define-color base_color ${lightBg};
    @define-color theme_unfocused_base_color ${lightBg};
    @define-color unfocused_base_color ${lightBg};

    /* Make [+], [⋮], and window controls (_, [], X) identical 20x20px squares */
    .titlebar headerbar button:not(.titlebutton):not(#_):not(#_),
    headerbar button:not(.titlebutton):not(#_):not(#_),
    headerbar togglebutton:not(.titlebutton):not(#_):not(#_),
    .titlebar headerbar .titlebutton:not(#_):not(#_),
    headerbar .titlebutton:not(#_):not(#_) {
      min-height: 16px;
      min-width: 16px;
      padding: 0;
      margin-top: 14px;
      margin-bottom: 14px;
    }

    /* Keep text buttons in GTK3 dialog headerbars readable */
    headerbar button.text-button:not(.titlebutton):not(#_):not(#_) {
      padding: 0 8px;
    }

    /* Keep linked button groups flush horizontally */
    headerbar .linked > button:not(.titlebutton):not(#_):not(#_) {
      margin-left: 0;
      margin-right: 0;
    }

    /* Override GTK3 white content surfaces */
    .view,
    entry,
    textview,
    textview text,
    treeview.view,
    iconview,
    flowbox {
      background-image: none;
      background-color: ${lightBg};
      color: #000000;
    }

    /* Keep selected rows and highlighted text legible */
    .view:selected,
    treeview.view:selected,
    iconview:selected,
    entry selection,
    textview text selection {
      background-color: #000080;
      color: #ffffff;
    }
  '';

  # ---- GTK4 / libadwaita Win95 theme ----
  gtk.gtk4.extraCss = ''
    /* ---- Legacy GTK4 named colors ---- */
    @define-color window_bg_color #c0c0c0;
    @define-color window_fg_color #000000;
    @define-color view_bg_color ${lightBg};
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
      --view-bg-color: ${lightBg};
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

    /* ---- Adaptive Title Bars ---- */
    toolbarview > .top-bar:not(#_):not(#_),
    .top-bar:not(#_):not(#_),
    headerbar:not(#_):not(#_) {
      background-image: linear-gradient(to right, #000080, #1084d0);
      background-color: #000080;
      color: #ffffff;
      border: none;
      box-shadow: none;
      min-height: 0;
      margin: 0;
    }

    headerbar:not(#_):not(#_) {
      padding: 2px 4px;
    }

    headerbar > windowhandle {
      min-height: 0;
    }

    headerbar windowtitle,
    headerbar .title,
    headerbar .subtitle {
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

    /* ---- General Buttons & ToggleButtons ---- */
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

    button.image-button,
    togglebutton.image-button {
      padding: 2px 4px;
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

    /* ---- HeaderBar Controls: Identical 24px Height & Baseline ---- */
    /* 1. Outer headerbar items get identical top/bottom margin (5px) so
          GTK4 valign:FILL never stretches them unevenly. */
    headerbar button:not(#_):not(#_),
    headerbar togglebutton:not(#_):not(#_),
    headerbar checkbutton:not(#_):not(#_),
    headerbar menubutton:not(#_):not(#_),
    headerbar splitbutton:not(#_):not(#_),
    headerbar dropdown:not(#_):not(#_),
    headerbar tabbutton:not(#_):not(#_),
    headerbar colorbutton:not(#_):not(#_),
    headerbar fontbutton:not(#_):not(#_),
    headerbar .linked:not(#_):not(#_),
    headerbar viewswitcher button:not(#_):not(#_) {
      margin: 5px 1px;
    }

    /* 2. Strip chrome from wrapper widgets and zero inner margins so
          compound controls match single buttons in height. */
    headerbar menubutton:not(#_):not(#_),
    headerbar splitbutton:not(#_):not(#_),
    headerbar dropdown:not(#_):not(#_),
    headerbar tabbutton:not(#_):not(#_),
    headerbar colorbutton:not(#_):not(#_),
    headerbar fontbutton:not(#_):not(#_),
    headerbar .linked:not(#_):not(#_) {
      background: transparent;
      border: none;
      box-shadow: none;
      padding: 0;
    }

    headerbar menubutton > button:not(#_):not(#_),
    headerbar menubutton > togglebutton:not(#_):not(#_),
    headerbar splitbutton > button:not(#_):not(#_),
    headerbar splitbutton > menubutton:not(#_):not(#_),
    headerbar splitbutton > menubutton > button:not(#_):not(#_),
    headerbar splitbutton > menubutton > togglebutton:not(#_):not(#_),
    headerbar dropdown > button:not(#_):not(#_),
    headerbar dropdown > togglebutton:not(#_):not(#_),
    headerbar tabbutton > button:not(#_):not(#_),
    headerbar colorbutton > button:not(#_):not(#_),
    headerbar fontbutton > button:not(#_):not(#_),
    headerbar .linked > button:not(#_):not(#_),
    headerbar .linked > togglebutton:not(#_):not(#_),
    headerbar .linked > menubutton:not(#_):not(#_),
    headerbar .linked > menubutton > button:not(#_):not(#_),
    headerbar .linked > menubutton > togglebutton:not(#_):not(#_) {
      margin: 0;
    }

    /* 3. Uniform Win95 raised bevel and exact 24px outer height
          (16px content + 4px padding + 4px border = 24px) */
    headerbar button:not(#_):not(#_),
    headerbar togglebutton:not(#_):not(#_),
    headerbar checkbutton:not(#_):not(#_),
    headerbar menubutton > button:not(#_):not(#_),
    headerbar menubutton > togglebutton:not(#_):not(#_),
    headerbar splitbutton > button:not(#_):not(#_),
    headerbar splitbutton > menubutton > button:not(#_):not(#_),
    headerbar splitbutton > menubutton > togglebutton:not(#_):not(#_),
    headerbar dropdown > button:not(#_):not(#_),
    headerbar tabbutton > button:not(#_):not(#_),
    headerbar viewswitcher button:not(#_):not(#_),
    windowcontrols > button:not(#_):not(#_) {
      background-image: none;
      background-color: #c0c0c0;
      color: #000000;
      border: 2px solid;
      border-color: #ffffff #404040 #404040 #ffffff;
      box-shadow: inset -1px -1px #808080, inset 1px 1px #dfdfdf;
      min-height: 16px;
      min-width: 16px;
      padding: 2px 3px;
      filter: none;
      opacity: 1;
    }

    /* Text buttons in headerbars (e.g. Cancel, Open, Save, ViewSwitcher) */
    headerbar button.text-button:not(#_):not(#_),
    headerbar togglebutton.text-button:not(#_):not(#_),
    headerbar viewswitcher button:not(#_):not(#_) {
      padding: 2px 10px;
    }

    headerbar button:hover:not(#_):not(#_),
    headerbar togglebutton:hover:not(#_):not(#_),
    headerbar menubutton > button:hover:not(#_):not(#_),
    headerbar splitbutton > button:hover:not(#_):not(#_),
    headerbar dropdown > button:hover:not(#_):not(#_),
    headerbar tabbutton > button:hover:not(#_):not(#_),
    headerbar viewswitcher button:hover:not(#_):not(#_),
    windowcontrols > button:hover:not(#_):not(#_) {
      background-color: #c8c8c8;
    }

    headerbar button:active:not(#_):not(#_),
    headerbar button:checked:not(#_):not(#_),
    headerbar togglebutton:active:not(#_):not(#_),
    headerbar togglebutton:checked:not(#_):not(#_),
    headerbar menubutton > button:active:not(#_):not(#_),
    headerbar menubutton > button:checked:not(#_):not(#_),
    headerbar splitbutton > button:active:not(#_):not(#_),
    headerbar splitbutton > menubutton > button:checked:not(#_):not(#_),
    headerbar dropdown > button:active:not(#_):not(#_),
    headerbar dropdown > button:checked:not(#_):not(#_),
    headerbar tabbutton > button:active:not(#_):not(#_),
    headerbar tabbutton:checked:not(#_):not(#_),
    headerbar viewswitcher button:active:not(#_):not(#_),
    headerbar viewswitcher button:checked:not(#_):not(#_),
    windowcontrols > button:active:not(#_):not(#_) {
      border-color: #404040 #ffffff #ffffff #404040;
      box-shadow: inset 1px 1px #808080, inset -1px -1px #dfdfdf;
    }

    headerbar button:disabled:not(#_):not(#_),
    headerbar togglebutton:disabled:not(#_):not(#_),
    headerbar menubutton > button:disabled:not(#_):not(#_),
    headerbar splitbutton > button:disabled:not(#_):not(#_),
    headerbar dropdown > button:disabled:not(#_):not(#_),
    headerbar tabbutton > button:disabled:not(#_):not(#_) {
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

    /* 4. Strip libadwaita's 24x24 padded gray box on windowcontrols > button > image
          so _, [], X match the exact 24px height of every other headerbar button */
    headerbar windowcontrols:not(#_):not(#_),
    windowcontrols:not(#_):not(#_) {
      margin: 5px 0;
      padding: 0;
    }

    windowcontrols > button:not(#_):not(#_) {
      margin: 0 1px;
    }

    headerbar windowcontrols > button > image:not(#_):not(#_),
    windowcontrols > button > image:not(#_):not(#_) {
      min-width: 16px;
      min-height: 16px;
      padding: 0;
      margin: 0;
      background-color: transparent;
      background-image: none;
      box-shadow: none;
    }

    /* ---- Text fields & Nautilus pathbar: sunken off-white address bar ---- */
    /* Keep outer textview background tinted without adding a double bevel border */
    textview {
      background-image: none;
      background-color: ${lightBg};
      color: #000000;
    }

    entry,
    searchentry,
    textview text,
    spinbutton,
    headerbar scrolledwindow:not(#_):not(#_) {
      background-image: none;
      background-color: ${lightBg};
      color: #000000;
      border: 2px solid;
      border-color: #808080 #ffffff #ffffff #808080;
      box-shadow: inset 1px 1px #404040;
      min-height: 16px;
    }

    headerbar entry:not(#_):not(#_),
    headerbar searchentry:not(#_):not(#_),
    headerbar spinbutton:not(#_):not(#_),
    headerbar scrolledwindow:not(#_):not(#_) {
      margin: 5px 2px;
    }

    /* Keep spacing between Nautilus pathbar and right-side menu button */
    headerbar scrolledwindow:not(#_):not(#_) {
      margin-right: 11px;
    }

    headerbar scrolledwindow viewport:not(#_):not(#_),
    headerbar scrolledwindow box:not(#_):not(#_) {
      background-image: none;
      background-color: ${lightBg};
      color: #000000;
      box-shadow: none;
      border: none;
    }

    /* Reset internal sub-buttons inside entries, search bars, spinbuttons,
       and pathbars so clear icons / +/- buttons stay flat inside the input */
    headerbar entry button:not(#_):not(#_),
    headerbar searchentry button:not(#_):not(#_),
    headerbar spinbutton button:not(#_):not(#_),
    headerbar scrolledwindow button:not(#_):not(#_),
    headerbar scrolledwindow togglebutton:not(#_):not(#_) {
      background-image: none;
      background-color: transparent;
      color: #000000;
      border: none;
      box-shadow: none;
      padding: 1px 6px;
      margin: 0;
      min-height: 0;
      min-width: 0;
    }

    headerbar entry button:hover:not(#_):not(#_),
    headerbar searchentry button:hover:not(#_):not(#_),
    headerbar spinbutton button:hover:not(#_):not(#_),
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
    tabview listview,
    treeview.view,
    iconview,
    flowbox {
      background-color: ${lightBg};
      color: #000000;
    }

    row:selected,
    listview > row:selected,
    .sidebar-pane listview > row:selected,
    listview.navigation-sidebar > row:selected,
    columnview row:selected,
    gridview > child:selected,
    treeview.view:selected,
    iconview:selected {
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
