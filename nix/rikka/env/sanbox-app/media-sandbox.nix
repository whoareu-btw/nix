{ lib, pkgs, ... }:

# Dedicated blacklist-style sandbox for media apps (e.g. mpv).
#
# Same model as looseApps in sanbox-app.nix, with two differences:
#   - /run/media is mounted read-only (instead of hidden with tmpfs) so media apps
#     can read removable drives without being able to modify or delete files on them.
#   - Audio, env, and appArgs are supported cleanly (audio defaults to true;
#     setting audio = false actively blocks /dev/snd, PulseAudio, and PipeWire).
#
# Setup:
#   1. Remove mpv (and any other media apps moved here) from looseApps in sanbox-app.nix
#      to avoid a /bin/mpv and .desktop priority collision during nixos-rebuild.
#   2. Add ./media-sandbox.nix to your NixOS `imports` list.

let
  esc = lib.escapeShellArg;

  # Hidden inside $HOME (relative to $HOME)
  secretDirs = [
    ".gvfs"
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
    # Private homes of strict apps and browser/Discord profiles
    ".sandbox"
  ];

  # System paths hidden inside the sandbox (/run/media is intentionally excluded here
  # and mounted read-only below instead)
  hiddenSystem = [
    "/boot"
    "/root"
    "/mnt"
    "/media"
    "/nix/var/nix/daemon-socket"
  ];

  # Builds a wrapper package for `bins` and copies matching .desktop files with
  # Exec= rewritten to the wrapper paths (x-scheme-handler entries are stripped).
  installWrapped = { pkg, bins, wrap }:
    pkgs.runCommand "${pkg.name}-media-bwrap" { } ''
      mkdir -p "$out/bin" "$out/share/applications"

      ${lib.concatMapStringsSep "\n" (b: ''
        if [ -e ${esc "${pkg}/bin/${b}"} ]; then
          cp ${esc "${wrap b}/bin/${b}"} "$out/bin/"${esc b}
        fi
      '') bins}

      for f in ${pkg}/share/applications/*.desktop; do
        [ -e "$f" ] || continue
        substitute "$f" "$out/share/applications/$(basename "$f")" \
          --replace-quiet "${pkg}/bin/" "$out/bin/"
        sed -i -E 's|x-scheme-handler/[^;]+;?||g' \
          "$out/share/applications/$(basename "$f")"
      done
    '';

  # Options of a mediaApps entry:
  #   pkg, bins   package and binary names to wrap
  #   net         network access (default false; true disables --unshare-net)
  #   qt          set QT_QPA_PLATFORMTHEME=xdgdesktopportal (default true)
  #   audio       audio access (default true; false blocks ALSA, PulseAudio, PipeWire)
  #   env         extra environment variables (attrset)
  #   appArgs     extra command-line arguments (list of strings)
  mkMediaSandboxed =
    { pkg
    , bins
    , net ? false
    , qt ? true
    , audio ? true
    , env ? { }
    , appArgs ? [ ]
    }:
    let
      envCmds = lib.concatStringsSep "\n"
        (lib.mapAttrsToList (k: v: "args+=(--setenv ${esc k} ${esc v})") env);
    in
    installWrapped {
      inherit pkg bins;
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap ];
        text = ''
          # Blacklist-style sandbox: real filesystem stays visible so media apps
          # can open file paths passed directly from a shell or file manager.
          args=(
            --dev-bind / /
            --ro-bind /etc /etc
            --cap-drop ALL
            --die-with-parent
            --new-session
            --setenv GTK_USE_PORTAL 1
            ${lib.optionalString (!net) "--unshare-net"}
            ${lib.optionalString qt "--setenv QT_QPA_PLATFORMTHEME xdgdesktopportal"}
          )

          # Read-only access to removable drives mounted under /run/media.
          # Checked with -d so bwrap never tries to create /run/media on "/".
          if [ -d /run/media ]; then
            args+=(--ro-bind /run/media /run/media)
          fi

          # Only overmount paths that exist: "/" is bound read-write, so bwrap would
          # otherwise try to create the missing mount point for real.
          for p in ${lib.escapeShellArgs hiddenSystem}; do
            if [ -d "$p" ]; then args+=(--tmpfs "$p"); fi
          done

          for d in ${lib.escapeShellArgs secretDirs}; do
            if [ -d "$HOME/$d" ]; then args+=(--tmpfs "$HOME/$d"); fi
          done

          ${envCmds}

          # In blacklist mode audio is already exposed, so only hide it when audio = false.
          ${lib.optionalString (!audio) ''
            if [ -d /dev/snd ]; then args+=(--tmpfs /dev/snd); fi
            runtime="''${XDG_RUNTIME_DIR:-}"
            if [ -n "$runtime" ]; then
              if [ -d "$runtime/pulse" ]; then args+=(--tmpfs "$runtime/pulse"); fi
              for s in "$runtime"/pipewire-*; do
                if [ -S "$s" ]; then args+=(--ro-bind /dev/null "$s"); fi
              done
            fi
            args+=(--unsetenv PULSE_SERVER --unsetenv PIPEWIRE_REMOTE)
          ''}

          exec bwrap "''${args[@]}" ${esc "${pkg}/bin/${bin}"} ${lib.escapeShellArgs appArgs} "$@"
        '';
      };
    };

  mediaApps = [
    {
      pkg = pkgs.mpv;
      bins = [ "mpv" ];
      audio = true;
      net = false;
      env = { LIBVA_DRIVER_NAME = "i965"; };
      appArgs = [ "--hwdec=auto-safe" ];
    }
  ];
in
{
  environment.systemPackages =
    lib.concatMap (a: [ a.pkg (lib.hiPrio (mkMediaSandboxed a)) ]) mediaApps;
}
