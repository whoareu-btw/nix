{ lib, pkgs, config, inputs, ... }:

# Two sandbox modes:
#
#   mkStrict     allowlist. Empty root, a private home per app, a filtered D-Bus, Wayland only,
#                a cleared environment. The app sees only what its entry in strictApps lists.
#   mkSandboxed  blacklist. The real filesystem stays visible, only secretDirs are hidden.
#                Kept for apps that must see your files (baobab).
#
# To add an app, copy an entry in strictApps. To move an app to loose mode, move its entry
# to looseApps (loose entries only understand pkg, bins, net and qt).

let
  # NixOS Unstable
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
  };

  esc = lib.escapeShellArg;

  noOpenHandler = pkgs.makeDesktopItem {
    name = "no-open";
    desktopName = "Block External App Redirects";
    exec = "${pkgs.coreutils}/bin/true %u";
    noDisplay = true;
  };

  # ======================================================================== shared lists

  # Loose mode and Steam only: hidden from apps that keep the real home visible
  # (relative to $HOME). Strict apps never see any of this, they get their own home.
  secretDirs = [
    ".var"
    ".ssh"
    ".pki"
    ".gnupg"
    ".aws"
    ".kube"
    ".nix-defexpr"
    ".password-store"
    ".config/gcloud"
    ".local/share/keyrings"
    # private homes of the strict apps, and the profiles of the browsers and Discord
    ".sandbox"
  ];

  # Loose mode only: system paths hidden inside the sandbox
  hiddenSystem = [
    "/boot"
    "/root"
    "/mnt"
    "/media"
    "/run/media"
    "/nix/var/nix/daemon-socket"
  ];

  # ---- portal picker allowlist ----
  # The GTK backend (the process that draws the file dialog) runs in bwrap with an empty
  # tmpfs as $HOME plus only these folders, so nothing else in $HOME can be browsed or even
  # seen in the dialog. A strict app can only open a picked file if the folder it is in is
  # also listed in that app's homeRw/homeRo, so keep the two in step.
  pickerDirs = [
    "Desktop"
    "Limau"
    "Documents"
    "Downloads"
    "Downloads-firefox"
    "Music"
    "Pictures"
    "Videos"
    "College"
    "os"
  ];

  # Read-only bits of $HOME the dialog needs to look right (theme, sidebar, bookmarks, apps)
  #pickerConfig = [
  #  ".config/dconf"
  #  ".config/gtk-3.0"
  #  ".config/gtk-4.0"
  #  ".config/user-dirs.dirs"
  #  ".local/share/applications"
  #  ".local/share/mime"
  #];

  pickerConfig = [
    ".config/dconf"
    ".config/gtk-3.0"
    ".config/gtk-4.0"
    ".config/user-dirs.dirs"
    ".gtkrc-2.0"
    ".local/share/applications"
    ".local/share/mime"
    ".local/share/themes"
    ".themes"
    ".local/share/icons"
    ".icons"
    ".nix-profile"
    ".local/state/nix"
  ];

    # homeRw: $HOME folders bound read-write, homeRo: files/dirs bound read-only,
  # net = false: empty network namespace. The rest of $HOME is an empty tmpfs.
  mkPortalSandboxed = { name, exe, homeRw ? [ ], homeRo ? [ ], net ? true, path ? [ ] }:
    let
      rwCmds = lib.concatMapStringsSep "\n"
        (p: "args+=(--bind-try \"$HOME\"/${esc p} \"$HOME\"/${esc p})") homeRw;
      roCmds = lib.concatMapStringsSep "\n"
        (p: "args+=(--ro-bind-try \"$HOME\"/${esc p} \"$HOME\"/${esc p})") homeRo;
      extraPath = lib.makeBinPath path;
    in
    pkgs.writeShellApplication {
      name = "xdg-desktop-portal-${name}-sandboxed";
      runtimeInputs = [ pkgs.bubblewrap ];
      text = ''
        args=(
          --dev-bind / /
          --tmpfs "$HOME"
          --cap-drop ALL
          --die-with-parent
          ${lib.optionalString (!net) "--unshare-net"}
        )
        ${lib.optionalString (path != [ ]) ''args+=(--setenv PATH "${extraPath}:$PATH")''}
        ${rwCmds}
        ${roCmds}
        exec bwrap "''${args[@]}" ${exe} "$@"
      '';
    };

  # Only backends that are actually enabled get a drop-in
  portalBackends =
    {
      gtk = {
        exe = "${pkgs.xdg-desktop-portal-gtk}/libexec/xdg-desktop-portal-gtk";
        homeRw = pickerDirs;
        homeRo = pickerConfig;
        net = false;
      };
    }
    // lib.optionalAttrs config.xdg.portal.wlr.enable {
      wlr = {
        exe = "${pkgs.xdg-desktop-portal-wlr}/libexec/xdg-desktop-portal-wlr";
        homeRo = [ 
          ".config/xdg-desktop-portal-wlr"
          ".config/rofi"
        ];
        net = false;
        path = [ pkgs.bash pkgs.rofi pkgs.slurp ];
      };
    }
    // lib.optionalAttrs config.programs.hyprland.enable {
      hyprland = {
        # use the module's package so the path matches the unit you are overriding
        exe = "${config.programs.hyprland.portalPackage}/libexec/xdg-desktop-portal-hyprland";
        homeRo = [ ".config/hypr/xdph.conf" ];
        net = false;
      };
    }
    // lib.optionalAttrs config.services.desktopManager.gnome.enable {
      # older nixpkgs: services.xserver.desktopManager.gnome.enable
      gnome = {
        exe = "${pkgs.xdg-desktop-portal-gnome}/libexec/xdg-desktop-portal-gnome";
        homeRw = pickerDirs;
        homeRo = pickerConfig;
        net = false;
      };
    };

  # ================================================================== packaging helper

  # Builds a small package holding the wrappers for the binaries in `bins` plus copies of the
  # app's .desktop files that point at those wrappers. It is installed with a higher priority
  # than the original package, so it takes over bin/<name> and the launcher entries while
  # icons, mime data etc. still come from the original.
  # List every binary name you actually launch; names the package doesn't have are skipped.
  installWrapped = { pkg, bins, wrap }:
    pkgs.runCommand "${pkg.name}-bwrap" { } ''
      mkdir -p "$out/bin" "$out/share/applications"

      ${lib.concatMapStringsSep "\n" (b: ''
        if [ -e "${pkg}/bin/${b}" ]; then
          cp ${wrap b}/bin/${b} "$out/bin/${b}"
        fi
      '') bins}

      # Same file names as the originals, with Exec= pointing at the wrappers
      for f in ${pkg}/share/applications/*.desktop; do
        [ -e "$f" ] || continue
        substitute "$f" "$out/share/applications/$(basename "$f")" \
          --replace-quiet "${pkg}/bin/" "$out/bin/"
        sed -i -E \
          -e 's|x-scheme-handler/osu|@OSU_SCHEME@|g' \
          -e 's|x-scheme-handler/[^;]+;?||g' \
          -e 's|@OSU_SCHEME@|x-scheme-handler/osu|g' \
          "$out/share/applications/$(basename "$f")"
      done
    '';

  # ======================================================================== loose mode

  mkSandboxed = { pkg, bins, net ? true, qt ? true }:
    installWrapped {
      inherit pkg bins;
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap ];
        text = ''
          # Blacklist-style sandbox: the real filesystem is visible, secrets are overmounted
          # with empty tmpfs.
          args=(
            --dev-bind / /
            --ro-bind /etc /etc
            --cap-drop ALL
            --die-with-parent
            --new-session
            --setenv GTK_USE_PORTAL 1
            --setenv GIO_USE_VFS local
            ${lib.optionalString (!net) "--unshare-net"}
            ${lib.optionalString qt "--setenv QT_QPA_PLATFORMTHEME xdgdesktopportal"}
          )

          # Only overmount paths that exist: "/" is bound read-write, so bwrap would
          # otherwise try to create the missing mount point for real.
          for p in ${lib.escapeShellArgs hiddenSystem}; do
            if [ -d "$p" ]; then args+=(--tmpfs "$p"); fi
          done

          for d in ${lib.escapeShellArgs secretDirs}; do
            if [ -d "$HOME/$d" ]; then args+=(--tmpfs "$HOME/$d"); fi
          done

          exec bwrap "''${args[@]}" ${pkg}/bin/${bin} "$@"
        '';
      };
    };

  # ====================================================================== strict mode

  # Read-only bits of the real $HOME every strict app gets, so it keeps your theme
  themeBinds = [
    ".config/gtk-3.0"
    ".config/gtk-4.0"
    ".config/dconf"
    ".config/qt5ct"
    ".config/qt6ct"
    ".config/Kvantum"
    ".config/kdeglobals"
    ".config/fontconfig"
    ".config/user-dirs.dirs"
    ".config/mimeapps.list"
    ".gtkrc-2.0"
    ".local/share/fonts"
    ".fonts"
    ".local/share/icons"
    ".icons"
    ".local/share/themes"
    ".themes"
    ".local/share/applications"
    ".local/share/mime"
  ];

  # Entries of /etc every strict app gets (read-only, skipped if missing)
  etcEntries = [
    "static"
    "firefox"
    "profiles"
    "profile"
    "set-environment"
    "bashrc"
    "fonts"
    "ssl"
    "pki"
    "ca-certificates"
    "resolv.conf"
    "hosts"
    "nsswitch.conf"
    "passwd"
    "group"
    "localtime"
    "zoneinfo"
    "os-release"
    "xdg"
    "dconf"
    "gtk-3.0"
    "gtk-4.0"
    "alsa"
    "asound.conf"
    "pulse"
    "pipewire"
  ];

  # The environment is cleared; only these variables are passed through (if set).
  # Add more per app through `env`.
  passEnv = [
    "USER"
    "LOGNAME"
    "LANG"
    "LANGUAGE"
    "LC_ALL"
    "LC_CTYPE"
    "LC_MESSAGES"
    "LC_TIME"
    "LC_NUMERIC"
    "LC_COLLATE"
    "LC_MONETARY"
    "LOCALE_ARCHIVE"
    "TZ"
    "TZDIR"
    "XDG_SESSION_TYPE"
    "XDG_CURRENT_DESKTOP"
    "XDG_SESSION_DESKTOP"
    "XCURSOR_THEME"
    "XCURSOR_SIZE"
    "GTK_THEME"
    "QT_STYLE_OVERRIDE"
    "QT_SCALE_FACTOR"
    "QT_AUTO_SCREEN_SCALE_FACTOR"
    "SSL_CERT_FILE"
    "NIX_SSL_CERT_FILE"
    "SSL_CERT_DIR"
    "NIX_PROFILES"
    "LIBVA_DRIVERS_PATH"
    "LIBVA_DRIVER_NAME"
  ];

  # Colon-separated search paths. Their entries are often aliases that don't exist inside
  # the sandbox (~/.nix-profile, /etc/profiles/per-user/<user>, where Home Manager puts your
  # themes, icon themes and Qt style plugins), so every entry is resolved to its real
  # /nix/store path before it is passed in.
  pathVars = [
    "PATH"
    "XDG_DATA_DIRS"
    "XDG_CONFIG_DIRS"
    "XCURSOR_PATH"
    "GTK_PATH"
    "GIO_EXTRA_MODULES"
    "QT_PLUGIN_PATH"
    "QML2_IMPORT_PATH"
    "TERMINFO_DIRS"
  ];

  # Handy per-app environment sets and device lists
  qtEnv = {
    QT_QPA_PLATFORM = "wayland";
    QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
  };
  ozoneEnv = {
    NIXOS_OZONE_WL = "1";
  };
  webcamDevices = [
    "/dev/video0"
    "/dev/video1"
    "/dev/video2"
    "/dev/video3"
  ];

  # Options of a strict entry:
  #   pkg, bins   package and the binaries to wrap
  #   name        private home is ~/.sandbox/<name> (default: first binary)
  #   net         network access (default true; false = empty network namespace)
  #   x11         give it your XWayland socket (default false; weakens isolation)
  #   audio       PipeWire/Pulse sockets (default false; this also allows the microphone)
  #   devices     extra device nodes, e.g. [ "/dev/video0" ] for a webcam
  #   homeRw      DIRECTORIES of your real home bound read-write at the same path
  #               (created if missing, so never list a file here)
  #   homeRo      files or directories of your real home bound read-only
  #   dbusTalk    session-bus names the app may call (portals are always allowed)
  #   dbusOwn     session-bus names the app may own (e.g. media-player names)
  #   env         extra environment variables
  #   appArgs     extra command-line arguments
  mkStrict =
    { pkg
    , bins
    , name ? builtins.head bins
    , net ? true
    , x11 ? false
    , audio ? false
    , openUri ? false
    , devices ? [ ]
    , homeRw ? [ ]
    , homeRo ? [ ]
    , dbusTalk ? [ ]
    , dbusOwn ? [ ]
    , env ? { }
    , appArgs ? [ ]
    }:
    let
      portalCalls = [
        "org.freedesktop.DBus.Properties.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.DBus.Introspectable.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.FileChooser.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.Settings.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.ScreenCast.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.Screenshot.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.Notification.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.Inhibit.*@/org/freedesktop/portal/desktop"
        "org.freedesktop.portal.Session.*@/org/freedesktop/portal/desktop/session/*"
      ] ++ lib.optional openUri
        "org.freedesktop.portal.OpenURI.*@/org/freedesktop/portal/desktop";

      # Policy of the filtered session bus (options go after the address/path pair)
      proxyArgs = lib.concatStringsSep " " (
        [ "--filter" ]
        ++ map (r: esc "--call=org.freedesktop.portal.Desktop=${r}") portalCalls
        ++ [ 
          (esc "--broadcast=org.freedesktop.portal.Desktop=org.freedesktop.portal.Request.*@/org/freedesktop/portal/desktop/request/*")
          (esc "--broadcast=org.freedesktop.portal.Desktop=org.freedesktop.portal.Session.*@/org/freedesktop/portal/desktop/session/*")
        ]
        ++ map (n: esc "--talk=${n}") dbusTalk
        ++ map (n: esc "--own=${n}") dbusOwn
      );

      # One bwrap argument per entry, generated here so an empty list leaves no empty loop
      etcCmds = lib.concatMapStringsSep "\n"
        (e: "args+=(--ro-bind-try /etc/${esc e} /etc/${esc e})") etcEntries;

      deviceCmds = lib.concatMapStringsSep "\n"
        (d: "args+=(--dev-bind-try ${esc d} ${esc d})") devices;

      rwCmds = lib.concatMapStringsSep "\n"
        (p: "mkdir -p \"$HOME\"/${esc p}\nargs+=(--bind \"$HOME\"/${esc p} \"$HOME\"/${esc p})")
        homeRw;

      roCmds = lib.concatMapStringsSep "\n"
        (p: "args+=(--ro-bind-try \"$HOME\"/${esc p} \"$HOME\"/${esc p})")
        (themeBinds ++ homeRo);

      envCmds = lib.concatStringsSep "\n"
        (lib.mapAttrsToList (k: v: "args+=(--setenv ${esc k} ${esc v})") env);
    in
    installWrapped {
      inherit pkg bins;
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap pkgs.xdg-dbus-proxy pkgs.coreutils ];
        text = ''
          runtime="''${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}"
          wayland="''${WAYLAND_DISPLAY:-wayland-0}"
          bus_address="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=$runtime/bus}"

          # Resolve every entry of a colon-separated path list to its real location
          # (see pathVars); entries that don't exist are dropped.
          resolve_path_list() {
            local list="$1" entry real out=""
            while [ -n "$list" ]; do
              entry="''${list%%:*}"
              if [ "$entry" = "$list" ]; then list=""; else list="''${list#*:}"; fi
              if [ -n "$entry" ]; then
                real="$(readlink -f "$entry" 2>/dev/null || true)"
                if [ -n "$real" ] && [ -e "$real" ]; then out="''${out:+$out:}$real"; fi
              fi
            done
            printf '%s' "$out"
          }

          # Private home of this app (persistent, invisible to every other app)
          mkdir -p "$HOME/.sandbox"
          chmod 700 "$HOME/.sandbox"
          home_dir="$HOME/.sandbox/${name}"
          mkdir -p "$home_dir"

          # Filtered session bus: the app only gets the names listed in its entry
          proxy_pid=""
          proxy_dir="$(mktemp -d "$runtime/sandbox-${name}-XXXXXX")"
          cleanup() {
            if [ -n "$proxy_pid" ]; then kill "$proxy_pid" 2>/dev/null || true; fi
            rm -rf "$proxy_dir"
          }
          trap cleanup EXIT

          xdg-dbus-proxy "$bus_address" "$proxy_dir/bus" ${proxyArgs} &
          proxy_pid=$!

          for _ in $(seq 1 100); do
            if [ -S "$proxy_dir/bus" ]; then break; fi
            sleep 0.05
          done
          if [ ! -S "$proxy_dir/bus" ]; then
            echo "xdg-dbus-proxy did not start" >&2
            exit 1
          fi

          args=(
            --unshare-all
            ${lib.optionalString net "--share-net"}
            --die-with-parent
            --new-session
            --cap-drop ALL
            --clearenv
            --setenv HOME "$HOME"
            --setenv XDG_RUNTIME_DIR "$runtime"
            --setenv WAYLAND_DISPLAY "$wayland"
            --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=$runtime/bus"
            --setenv GTK_USE_PORTAL 1

            --proc /proc
            --dev /dev
            --tmpfs /tmp
            --perms 0700 --tmpfs "$runtime"
            --ro-bind /nix/store /nix/store
            --ro-bind /run/current-system/sw /run/current-system/sw
            --ro-bind-try /bin /bin
            --ro-bind /sys /sys

            --ro-bind "$runtime/$wayland" "$runtime/$wayland"
            --bind "$proxy_dir/bus" "$runtime/bus"
            --bind-try "$runtime/doc" "$runtime/doc"
          )

          ${etcCmds}

          # GPU
          args+=(
            --dev-bind-try /dev/dri /dev/dri 
            --ro-bind-try /run/opengl-driver /run/opengl-driver
            --ro-bind-try /run/opengl-driver-32 /run/opengl-driver-32
            --setenv LIBVA_DRIVERS_PATH /run/opengl-driver/lib/dri
          )
          for n in /dev/nvidia*; do
            if [ -e "$n" ]; then args+=(--dev-bind "$n" "$n"); fi
          done

          ${lib.optionalString audio ''
            args+=(--ro-bind-try "$runtime/pulse/native" "$runtime/pulse/native")
            args+=(--ro-bind-try "$runtime/pipewire-0" "$runtime/pipewire-0")
          ''}

          ${lib.optionalString x11 ''
            if [ -n "''${DISPLAY:-}" ]; then
              args+=(--ro-bind-try /tmp/.X11-unix /tmp/.X11-unix --setenv DISPLAY "$DISPLAY")
            fi
          ''}

          ${deviceCmds}

          # Private home first, then the parts of your real home this app may use
          args+=(--bind "$home_dir" "$HOME")
          ${rwCmds}
          ${roCmds}

          # Environment: cleared above, pass through only the allowlist, then per-app extras
          for v in ${lib.escapeShellArgs passEnv}; do
            if [ -n "''${!v+x}" ]; then args+=(--setenv "$v" "''${!v}"); fi
          done
          for v in ${lib.escapeShellArgs pathVars}; do
            if [ -n "''${!v+x}" ]; then args+=(--setenv "$v" "$(resolve_path_list "''${!v}")"); fi
          done
          ${envCmds}

          bwrap "''${args[@]}" ${pkg}/bin/${bin} ${lib.escapeShellArgs appArgs} "$@"
        '';
      };
    };

  # ================================================================================ apps

  # Strict: they see only what is listed here. The first run of an app starts with an empty
  # private home (~/.sandbox/<name>), so settings are fresh unless you bind the existing
  # directory from your real home with homeRw/homeRo.
  #
  # Files picked in the portal dialog only exist inside an app if the folder they are in is
  # listed in its homeRw/homeRo. Add the folders you upload from.
  strictApps = [
    {
      pkg = pkgs.librewolf;
      bins = [ "librewolf" ];
      audio = true;
      homeRw = [ "Downloads" ];
      homeRo = [ "Documents" "Pictures" "Videos" "Downloads-chrome" "Downloads-firefox" "project" ];
      dbusTalk = [ "org.freedesktop.Notifications" "org.freedesktop.ScreenSaver" ];
      dbusOwn = [ "org.mpris.MediaPlayer2.*" "org.mozilla.librewolf.*" ];
      env = { 
        MOZ_ENABLE_WAYLAND = "1";
        LIBVA_DRIVER_NAME = "iHD";
      };
    }
    {
      pkg = config.programs.firefox.finalPackage;
      bins = [ "firefox" ];
      audio = true;
      devices = webcamDevices;
      homeRw = [ "Downloads-firefox" ];
      homeRo = [ "Documents" "Pictures" "Videos" "College" ];
      dbusTalk = [ "org.freedesktop.Notifications" "org.freedesktop.ScreenSaver" ];
      dbusOwn = [ "org.mpris.MediaPlayer2.*" "org.mozilla.firefox.*" ];
      env = {
        MOZ_ENABLE_WAYLAND = "1";
        LIBVA_DRIVER_NAME = "iHD";
      };
    }
    {
      pkg = pkgs.obsidian;
      bins = [ "obsidian" ];
      audio = true;
      homeRw = [ "Documents" "Limau" ];
      dbusTalk = [ "org.freedesktop.Notifications" ];
      env = ozoneEnv;
    }
    {
      pkg = pkgs.obs-studio;
      bins = [ "obs" ];
      x11 = true;
      net = false;
      audio = true;
      devices = webcamDevices;
      homeRw = [ "Videos" ];
      dbusTalk = [
        "org.freedesktop.Notifications"
        "org.kde.StatusNotifierWatcher"
      ];
      dbusOwn = [ "org.kde.StatusNotifierItem-2-1" ];
      env = qtEnv // { LIBVA_DRIVER_NAME = "i965"; };
    }
    {
      pkg = pkgs.kdePackages.kdenlive;
      bins = [ "kdenlive" ];
      x11 = true;
      net = false;
      audio = true;
      homeRw = [ "Videos" ];
      homeRo = [ "Pictures" "Music" ];
      dbusTalk = [ "org.freedesktop.Notifications" ];
      # Kdenlive registers org.kde.kdenlive-<pid> and refuses to run without it. Inside the
      # sandbox's own PID namespace the pid is always 2. The proxy only supports ".*" suffix
      # wildcards, so the exact name is the narrowest entry. Two Kdenlive windows at the same
      # time would both ask for it, so only the first one starts.
      dbusOwn = [ "org.kde.kdenlive-2" ];
      env = qtEnv;
    }
    {
      # Already a bwrap container (FHS) and a Qt app with its own bundled Qt, which needs X11.
      # This puts the strict sandbox around that container. If it fails to start, move it to
      # looseApps (and use the grep check from earlier to see whether it is sandboxed at all).
      pkg = pkgs.onlyoffice-desktopeditors;
      bins = [ "onlyoffice-desktopeditors" ];
      x11 = true;
      net = false;
      homeRw = [ "Documents" "College" ];
      homeRo = [ "Pictures" ];
      env = {
        LD_LIBRARY_PATH = "${lib.makeLibraryPath [ pkgs.libglvnd pkgs.mesa ]}:/run/opengl-driver/lib";
        QT_STYLE_OVERRIDE = "";
      };
    }
    {
      pkg = pkgs.osu-lazer-bin;
      bins = [ "osu!" ];
      name = "osu";
      audio = true;
      homeRo = [ "Osu-folder" ];
      dbusTalk = [ "org.freedesktop.Notifications" ];
      env = { 
        SDL_VIDEODRIVER = "wayland";
        LIBGL_DRIVERS_PATH = "/run/opengl-driver/lib/dri";
        __EGL_VENDOR_LIBRARY_FILENAMES = "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json";
      };
    }
  ];

  looseApps = [ ];
in
{
  # Install both: the original package (icons, mime data, ...) and the wrapper with
  # higher priority, which wins for bin/ and the .desktop files.
  environment.systemPackages =
    [ noOpenHandler ]
    ++ lib.concatMap (a: [ a.pkg (lib.hiPrio (mkStrict a)) ]) strictApps
    ++ lib.concatMap (a: [ a.pkg (lib.hiPrio (mkSandboxed a)) ]) looseApps;

  xdg.mime = {
    enable = true;
    defaultApplications = {
      "application/x-osu-beatmap-archive" = "osu!.desktop";
      "application/x-osu-skin" = "osu!.desktop";
      "application/x-osu-replay" = "osu!.desktop";
      "x-scheme-handler/osu" = "osu!.desktop";
      "x-scheme-handler/http" = "no-open.desktop";
      "x-scheme-handler/https" = "no-open.desktop";
      "x-scheme-handler/discord" = "no-open.desktop";
      "x-scheme-handler/steam" = "no-open.desktop";
      "x-scheme-handler/steamlink" = "no-open.desktop";
      "x-scheme-handler/tg" = "no-open.desktop";
      "x-scheme-handler/vscode" = "no-open.desktop";
      "x-scheme-handler/mailto" = "no-open.desktop";
      "x-scheme-handler/magnet" = "no-open.desktop";
    };
    removedAssociations = {
      "x-scheme-handler/discord" = [ "vesktop.desktop" "discord.desktop" ];
      "x-scheme-handler/steam" = [ "steam.desktop" ];
      "x-scheme-handler/steamlink" = [ "steam.desktop" ];
    };
  };

  # Portal configurations
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    wlr.settings.screencast = {
      chooser_type = "dmenu";
      chooser_cmd = "${pkgs.rofi}/bin/rofi -dmenu -p 'Share'";
    };

    # File dialogs -> GTK, screen capture -> wlr
    config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
    };
  };

  # Backends only. Never the xdg-desktop-portal frontend (see the note above).
  systemd.user.services = lib.mapAttrs'
    (n: b: lib.nameValuePair "xdg-desktop-portal-${n}" {
      overrideStrategy = "asDropin";
      serviceConfig.ExecStart = [
        "" # clear the original ExecStart
        "${mkPortalSandboxed (b // { name = n; })}/bin/xdg-desktop-portal-${n}-sandboxed"
      ];
    })
    portalBackends;

  programs.steam = {
    enable = true;

    extraPackages = with pkgs; [
      vulkan-tools
      libva-utils
    ];

    extraCompatPackages = with pkgs; [
      proton-ge-bin
      unstable.dwproton-bin
    ];

    package = pkgs.steam.override {
       extraPreBwrapCmds = ''
        mkdir -p "$HOME/.sandbox/steam"
        chmod 700 "$HOME/.sandbox/steam"

        hide=()
        for p in /boot /root /mnt /media /run/media /nix/var/nix/daemon-socket; do
          if [ -d "$p" ]; then
            hide+=(--tmpfs "$p")
          fi
        done
      '';

      extraBwrapArgs = [
        "--tmpfs" "$HOME"
        "--bind" "$HOME/.sandbox/steam" "$HOME"

        "\"\${hide[@]}\""

        "--new-session"
        "--cap-drop" "ALL"
      ];

      extraEnv = {
        LIBVA_DRIVER_NAME = "i965";
      };

      extraArgs = "-system-composer";
    };
  };

  programs.firefox = {
    enable = true;
    preferencesStatus = "locked";

    policies = {
      # Basic policies
      DisableAccounts = true;
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisplayBookmarksToolbar = "never";
      GenerativeAI = {
        Enabled = false;
        Chatbot = false;
        LinkPreviews = false;
        TabGroups = false;
        SmartWindow = false;
        Locked = true;
      };

      # Home page and new page
      Homepage = {
        StartPage = "none";
        Locked = true;
      };

      NewTabPage = false;

      SearchEngines = {
        Add = [
          {
            Name = "DuckDuckGo No-AI";
            URLTemplate = "https://noai.duckduckgo.com/?q={searchTerms}&noai=1&t=h_&ia=web";
            Method = "GET";
            Alias = "ddgnoai";
          }
        ];
        Default = "DuckDuckGo No-AI";
        DefaultPrivate = "DuckDuckGo No-AI";
        Remove = [
          "Bing"
          "Perplexity"
        ];
      };

      # Stops Firefox Suggest web & sponsored sites in the address bar
      FirefoxSuggest = {
        WebSuggestions = false;
        SponsoredSuggestions = false;
        ImproveSuggest = false;
        Locked = true;
      };

      # Some extensions and more
      Preferences = {
        "extensions.activeThemeID" = {
          Value = "{43491fb0-fbc0-4e53-9c80-444d97462165}";
          Status = "user";
          Type = "string";
        };
        "layout.css.prefers-color-scheme.content-override" = {
          Value = 0; 
          Status = "default";
          Type = "number";
        };
      };

      DNSOverHTTPS = {
        Enabled = true;
        ProviderURL = "https://dns.quad9.net/dns-query";
        Locked = true; 
        Fallback = false; 
      };

      EnableTrackingProtection = {
        Value = true;
        Locked = true;
        Category = "strict";
      };
      HttpsOnlyMode = "force_enabled";

      FirefoxHome = {
        TopSites = false;
        Highlights = false;
        SponsoredStories = false;
        Pocket = false;
        Locked = true;
      };

      ExtensionSettings = let
        moz = short: "https://addons.mozilla.org/firefox/downloads/latest/${short}/latest.xpi";
      in {
        #"*".installation_mode = "blocked";
        "*".allowed_types = [ "theme" ];

        "uBlock0@raymondhill.net" = {
          install_url       = moz "ublock-origin";
          installation_mode = "force_installed";
          updates_disabled  = true;
          private_browsing  = true;
        };

        "{9a41dee2-b924-4161-a971-7fb35c053a4a}" = {
          install_url       = moz "enhanced-h264ify";
          installation_mode = "force_installed";
          updates_disabled  = false;
          default_area      = "navbar";
          private_browsing  = true;
        };

        "{43491fb0-fbc0-4e53-9c80-444d97462165}" = {
          install_url       = moz "hololive-hoshimachi-suisei";
          installation_mode = "force_installed";
        };
      };

      "3rdparty" = {
        Extensions = {
          "uBlock0@raymondhill.net" = {
            adminSettings = {
              selectedFilterLists = [
                "user-filters"
                "ublock-filters"
                "ublock-badware"
                "ublock-privacy"
                "ublock-quick-fixes"
                "ublock-unbreak"
                "easylist"
                "adguard-generic"
                "easyprivacy"
                "adguard-spyware-url"
                "block-lan"
                "urlhaus-1"
                "curben-phishing"
                "plowe-0"
                "fanboy-cookiemonster"
                "ublock-cookies-easylist"
              ];
            };
          };
        };
      };
    };

    preferences = {
      # Security
      "privacy.resistFingerprinting" = false;
      "privacy.fingerprintingProtection" = true;
      "privacy.fingerprintingProtection.overrides" = "+AllTargets,-JSDateTimeUTC";

      # Sidebar
      "sidebar.revamp" = true;
      "sidebar.verticalTabs" = true;
      "sidebar.position_start" = true;
      "sidebar.visibility" = "always-show";
      "sidebar.expandOnHover" = false;
      "sidebar.main.tools" = "history,bookmarks";
      "sidebar.animation.enabled" = false;

      # Some stuff
      "widget.use-xdg-desktop-portal.file-picker" = 1;
      "media.hardware-video-decoding.force-enabled" = true;
      "browser.urlbar.autoFill" = false;
      "browser.urlbar.autoFill.adaptiveHistory.enabled" = false;
      "browser.urlbar.suggest.topsites" = false;
      "browser.urlbar.suggest.history" = false; 
      "browser.urlbar.suggest.bookmark" = false;
      "browser.urlbar.suggest.openpage" = false;
      "browser.urlbar.suggest.recentsearches" = false; 
      "browser.urlbar.suggest.quickactions" = false;   
    };
  };
}
