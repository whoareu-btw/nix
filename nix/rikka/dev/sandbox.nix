{ config, lib, pkgs, ... }:

let
  esc = lib.escapeShellArg;

  # Uses your NixOS-configured Neovim (plugins/LSPs) if enabled, otherwise pkgs.neovim
  nvimPkg =
    if config.programs.neovim.enable
    then config.programs.neovim.finalPackage
    else pkgs.neovim;

  # Minimal /etc entries for DNS, TLS certificates, user lookup, and basic fonts (no GTK/dconf)
  baseEtcEntries = [
    "static"
    "profiles"
    "profile"
    "set-environment"
    "bashrc"
    "fonts"
    "ssl"
    "pki"
    "ca-certificates"
    "hosts"
    "nsswitch.conf"
    "passwd"
    "group"
    "localtime"
    "zoneinfo"
    "os-release"
  ];

  passEnv = [
    "USER"
    "LOGNAME"
    "TERM"
    "COLORTERM"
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
    "SSL_CERT_FILE"
    "NIX_SSL_CERT_FILE"
    "SSL_CERT_DIR"
    "NIX_PROFILES"
  ];

  pathVars = [
    "PATH"
    "XDG_DATA_DIRS"
    "XDG_CONFIG_DIRS"
    "TERMINFO_DIRS"
  ];

  installWrapped = { pkg, bins, wrap }:
    pkgs.runCommand "${pkg.name}-bwrap" { } ''
      mkdir -p "$out/bin" "$out/share/applications"

      ${lib.concatMapStringsSep "\n" (b: ''
        if [ -e "${pkg}/bin/${b}" ]; then
          cp ${wrap b}/bin/${b} "$out/bin/${b}"
        fi
      '') bins}

      for f in ${pkg}/share/applications/*.desktop; do
        [ -e "$f" ] || continue
        substitute "$f" "$out/share/applications/$(basename "$f")" \
          --replace-quiet "${pkg}/bin/" "$out/bin/"
      done
    '';

  mkStrictEditor =
    { pkg
    , bins
    , name ? builtins.head bins
    , net ? true
    , dbus ? false
    , newSession ? true
    , gui ? false
    , homeRw ? [ ]
    , homeRo ? [ ]
    , dbusTalk ? [ ]
    , dbusOwn ? [ ]
    , env ? { }
    , appArgs ? [ ]
    }:
    let
      proxyArgs = lib.concatStringsSep " " (
        [ "--filter" (esc "--talk=org.freedesktop.portal.*") ]
        ++ map (n: esc "--talk=${n}") dbusTalk
        ++ map (n: esc "--own=${n}") dbusOwn
      );

      etcList = baseEtcEntries
        ++ lib.optional net "resolv.conf"
        ++ lib.optional gui "xdg";

      etcCmds = lib.concatMapStringsSep "\n"
        (e: "args+=(--ro-bind-try /etc/${esc e} /etc/${esc e})") etcList;

      rwCmds = lib.concatMapStringsSep "\n"
        (p: "mkdir -p \"$HOME\"/${esc p}\nargs+=(--bind \"$HOME\"/${esc p} \"$HOME\"/${esc p})")
        homeRw;

      roCmds = lib.concatMapStringsSep "\n"
        (p: "args+=(--ro-bind-try \"$HOME\"/${esc p} \"$HOME\"/${esc p})")
        homeRo;

      envCmds = lib.concatStringsSep "\n"
        (lib.mapAttrsToList (k: v: "args+=(--setenv ${esc k} ${esc v})") env);
    in
    installWrapped {
      inherit pkg bins;
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap pkgs.coreutils ]
          ++ lib.optional dbus pkgs.xdg-dbus-proxy;
        text = ''
          runtime="''${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}"
          wayland="''${WAYLAND_DISPLAY:-wayland-0}"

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

          mkdir -p "$HOME/.sandbox"
          chmod 700 "$HOME/.sandbox"
          home_dir="$HOME/.sandbox/${name}"
          mkdir -p "$home_dir"

          ${lib.optionalString dbus ''
            bus_address="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=$runtime/bus}"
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
          ''}

          args=(
            --unshare-all
            ${lib.optionalString net "--share-net"}
            --hostname sandbox
            --die-with-parent
            ${lib.optionalString newSession "--new-session"}
            --cap-drop ALL
            --clearenv
            --setenv HOME "$HOME"
            --setenv XDG_RUNTIME_DIR "$runtime"
            --setenv WAYLAND_DISPLAY "$wayland"
            --setenv GTK_USE_PORTAL 0

            --proc /proc
            --dev /dev
            --tmpfs /tmp
            --perms 0700 --tmpfs "$runtime"
            --ro-bind /nix/store /nix/store
            --ro-bind /run/current-system/sw /run/current-system/sw
            --ro-bind-try /bin /bin
          )

          ${lib.optionalString dbus ''
            args+=(
              --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=$runtime/bus"
              --bind "$proxy_dir/bus" "$runtime/bus"
            )
          ''}

          ${etcCmds}

          ${lib.optionalString gui ''
            args+=(
              --ro-bind /sys /sys
              --ro-bind "$runtime/$wayland" "$runtime/$wayland"
              --dev-bind-try /dev/dri /dev/dri
              --ro-bind-try /run/opengl-driver /run/opengl-driver
              --ro-bind-try /run/udev /run/udev
            )
            for n in /dev/nvidia*; do
              if [ -e "$n" ]; then args+=(--dev-bind "$n" "$n"); fi
            done
          ''}

          # Private home first (~/.sandbox/<name>), then explicit project & editor paths
          args+=(--bind "$home_dir" "$HOME")
          ${rwCmds}
          ${roCmds}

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

  editorApps = [
    {
      pkg = pkgs.vscode;
      bins = [ "code" ];
      net = true;
      dbus = true;
      newSession = true;
      gui = true;
      homeRw = [
        ".config/Code"
        ".vscode"
        "project"
        "code"
      ];
      homeRo = [
        # Optional: git inside the integrated terminal
        # ".gitconfig"
      ];
      env = {
        NIXOS_OZONE_WL = "1";
      };
      # Keeps cli.js (PID 2) alive until VS Code closes so bwrap's PID namespace persists
      appArgs = [ "--wait" ];
    }
    {
      pkg = nvimPkg;
      bins = [ "nvim" ];
      net = true;
      dbus = false;
      newSession = false;
      gui = false;
      homeRw = [
        ".cache/nvim"
        ".config/nvim"
        ".local/share/nvim"
        ".local/state/nvim"
        "project"
        "code"
        "git"
      ];
      homeRo = [
        # Optional: git inside Neovim
        # ".gitconfig"
      ];
      env = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };
    }
  ];
in
{
  environment.systemPackages =
    lib.concatMap (a: [ a.pkg (lib.hiPrio (mkStrictEditor a)) ]) editorApps;
}
