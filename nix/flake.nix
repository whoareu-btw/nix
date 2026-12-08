{
  description = "Haruuuuuu";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    notify-rs = {
      url = "github:whoareu-btw/notify-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, nixpkgs-unstable, home-manager, ... }: {
    nixosConfigurations.tsuyu = nixpkgs.lib.nixosSystem {

      system = "x86_64-linux";

      specialArgs = {
        inherit inputs;
      };

      modules = [
        ./configuration.nix

        home-manager.nixosModules.default
        {
          home-manager = {
            useGlobalPkgs = true;
            users.haru = ./hanabi/home.nix;
            backupFileExtension = "backup";
          };
        }

        ({ pkgs, ... }: {
          environment.systemPackages = [
            inputs.notify-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        })
      ];
    };
  };
}
