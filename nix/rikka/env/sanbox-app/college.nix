{ lib, pkgs, ... }:

# Sandboxes SimulIDE the same way as browser-bwrap.nix: the real filesystem stays visible,
# secret directories are replaced by empty tmpfs, and the network is cut off.
# Standalone on purpose: add it to `imports` next to your other modules.

let
  # Hidden from the app (relative to $HOME)
  secretDirs = [
    ".ssh"
    ".gnupg"
    ".aws"
    ".kube"
    ".password-store"
    ".config/gcloud"
    ".local/share/keyrings"
  ];

  # System paths hidden inside the sandbox
  hiddenSystem = [
    "/boot"
    "/root"
    "/mnt"
    "/media"
    "/run/media"
    "/nix/var/nix/daemon-socket"
  ];

  # Set to true to give an app network access again (false = new empty network
  # namespace, only loopback inside).
  allowNet = {
    simulide = false;
  };

  # Same helper as in browser-bwrap.nix, plus a `net` switch. Installed with a higher
  # priority than the original package, so it takes over bin/<name> and the .desktop files.
  mkSandboxed = { pkg, bins, net ? true }:
    let
      wrap = bin: pkgs.writeShellApplication {
        name = bin;
        runtimeInputs = [ pkgs.bubblewrap ];
        text = ''
          args=(
            --dev-bind / /
            --ro-bind /etc /etc
            --cap-drop ALL
            --die-with-parent
            --new-session
            ${lib.optionalString (!net) "--unshare-net"}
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
  # hiPrio: wins over a plain copy of the same package installed elsewhere,
  # so you don't have to remove your existing entry.
  environment.systemPackages = [
    pkgs.simulide
    (lib.hiPrio (mkSandboxed {
      pkg = pkgs.simulide;
      bins = [ "simulide" ];
      net = allowNet.simulide;
    }))
  ];
}
