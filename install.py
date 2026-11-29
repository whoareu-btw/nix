from pathlib import Path
import shutil
import socket
import subprocess
import sys

DIR = Path(__file__).resolve().parent
SRC = DIR / "nix"
DEST = Path("/etc/nixos")

FLAKE_HOST = sys.argv[1] if len(sys.argv) > 1 else socket.gethostname()

def ins():
  print("Using sudo")

  if not SRC.exists():
    print(f"Skipped (Source not found: {SRC})")
    return

  subprocess.run(["sudo", "cp", "-r", f"{SRC}/.", str(DEST)], check=True)
  print(f"Copied NixOS dots -> {DEST}")

def reb():
  flake_target = f"{DEST}#{FLAKE_HOST}"
  choice = input("\nRebuild system [y/N]?").strip().lower()
  if choice == "y":
    subprocess.run(["sudo", "nixos-rebuild", "switch", "--flake", flake_target], check=True)
  else:
    print("Do it yourself")

if __name__ == '__main__':
  try:
    ins()
    reb()
  except subprocess.CalledProcessError as err:
    print(f"\nCommand failed with exit code {err.returncode}.", file=sys.stderr)
    sys.exit(err.returncode)
  except KeyboardInterrupt:
    print("\nCancelled.")
    sys.exit(130)
