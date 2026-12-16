{ lib, pkgs, inputs, ... }:

let
  # NixOS Unstable
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
  };
  
  # Hidden from the sandboxed apps (relative to $HOME). The portal picker uses an
  # allowlist instead, see pickerDirs below.
  secretDirs = [
    ".var"
    ".ssh"
    ".gnupg"
    ".aws"
    ".kube"
    ".nix-defexpr"
    ".password-store"
    ".config/gcloud"
    ".local/share/keyrings"
  ];

  # System paths hidden inside the sandbox.
  # /usr and /var from your firejail profile are left out on purpose: they are the
  # likeliest to break things and are mostly root-owned anyway. Add them back if you want.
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
  # seen in the dialog. Add folders you want to be able to pick files from.
  pickerDirs = [
    "Desktop"
    "Documents"
    "Downloads"
    "Downloads-chrome"
    "Music"
    "Pictures"
    "Videos"
    "College"
    "os"
  ];

  # Read-only bits of $HOME the dialog needs to look right (theme, sidebar, bookmarks, apps)
  pickerConfig = [
    ".config/dconf"
    ".config/gtk-3.0"
    ".config/gtk-4.0"
    ".config/user-dirs.dirs"
    ".local/share/applications"
    ".local/share/mime"
  ];

  portalGtkSandboxed = pkgs.writeShellApplication {
    name = "xdg-desktop-portal-gtk-sandboxed";
    runtimeInputs = [ pkgs.bubblewrap ];
    text = ''
      args=(
        --dev-bind / /
        --tmpfs "$HOME"
        --cap-drop ALL
        --die-with-parent
      )

      # -try variants skip folders that don't exist
      for d in ${lib.escapeShellArgs pickerDirs}; do
        args+=(--bind-try "$HOME/$d" "$HOME/$d")
      done
      for p in ${lib.escapeShellArgs pickerConfig}; do
        args+=(--ro-bind-try "$HOME/$p" "$HOME/$p")
      done

      exec bwrap "''${args[@]}" ${pkgs.xdg-desktop-portal-gtk}/libexec/xdg-desktop-portal-gtk "$@"
    '';
  };

  # Builds a small package holding bwrap wrappers for the binaries in `bins` plus copies
  # of the app's .desktop files that point at those wrappers. It is installed with a
  # higher priority than the original package, so it takes over bin/<name> and the
  # launcher entries while icons, mime data etc. still come from the original.
  # List every binary name you actually launch; names the package doesn't have are skipped.
  mkSandboxed = { pkg, bins, net ? true, qt ? true }:
    let
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap ];
        text = ''
          # Blacklist-style sandbox, like the firejail profiles: the real filesystem is
          # visible, secrets are overmounted with empty tmpfs. (A tmpfs home + allowlist is
          # stronger, but then files picked in the portal dialog would not exist inside.)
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
    in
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
      done
    '';
in
{
  # Install both: the original package (icons, mime data, ...) and the wrapper with
  # higher priority, which wins for bin/ and the .desktop files.
  environment.systemPackages = lib.concatMap
    (a: [ a.pkg (lib.hiPrio (mkSandboxed a)) ])
    [
      {
        pkg = pkgs.librewolf;
        bins = [ "librewolf" ];
      }
      {
        pkg = pkgs.google-chrome;
        bins = [ "google-chrome-stable" "google-chrome" ];
      }
      {
        pkg = pkgs.discord;
        bins = [ "discord" "Discord" ];
      }
      {
        pkg = pkgs.mpv;
        bins = [ "mpv" ];
        net = false;
      }
      {
        pkg =  pkgs.obsidian;
        bins = [ "obsidian" ];
      }
      {
        pkg = pkgs.obs-studio;
        bins = [ "obs" ]; 
        qt = true;
      }
      {
        pkg = pkgs.kdePackages.kdenlive;
        bins = [ "kdenlive" ];
        qt = true;
      }
      {
        pkg = pkgs.onlyoffice-desktopeditors;
        bins= [ "onlyoffice-desktopeditors" ];
      }
    ];

  # Portal configurations
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    # File dialogs -> GTK, screen capture -> wlr
    config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
    };
  };

  # Run the GTK backend inside the allowlist sandbox above.
  # GTK backend ONLY. Do not sandbox xdg-desktop-portal (the frontend) like this: it must be
  # able to open /proc/<pid>/root of its callers, or it answers every request with
  # "Access denied".
  systemd.user.services.xdg-desktop-portal-gtk = {
    overrideStrategy = "asDropin";
    serviceConfig.ExecStart = [
      "" # clear the original ExecStart first
      "${portalGtkSandboxed}/bin/xdg-desktop-portal-gtk-sandboxed"
    ];
  };

  programs.steam = {
    enable = true;

    extraCompatPackages = with pkgs; [
      proton-ge-bin
      unstable.dwproton-bin
    ];
    
    package = pkgs.steam.override {
      # Build a list of --tmpfs arguments for the secret dirs that exist
      extraPreBwrapCmds = ''
        hide=()
        for d in ${lib.escapeShellArgs secretDirs}; do
          if [ -d "$HOME/$d" ]; then hide+=(--tmpfs "$HOME/$d"); fi
        done
      '';
      # Spliced into Steam's bwrap command line, so the array expands there
      extraBwrapArgs = [ ''"''${hide[@]}"'' ];
    };
  };
}
