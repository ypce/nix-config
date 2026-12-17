{
  description = "nix-darwin and Home Manager config for Seaholly and the work Mac";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
  };

  outputs =
    inputs:
    let
      system = "aarch64-darwin";
      pkgs = inputs.nixpkgs.legacyPackages.${system};

      mkHost =
        host: configDir:
        inputs.nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./system.nix
            ./hosts/${host}/system.nix
            inputs.home-manager.darwinModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = { inherit configDir; };
                users.vp.imports = [
                  ./home
                  ./hosts/${host}/home.nix
                ];
              };
            }
          ];
        };
    in
    {
      formatter.${system} = pkgs.nixfmt-tree;

      checks.${system} = {
        lint =
          pkgs.runCommand "lint"
            {
              nativeBuildInputs = [
                pkgs.statix
                pkgs.deadnix
                pkgs.nixfmt
              ];
            }
            ''
              statix check --config ${./statix.toml} ${./.}
              deadnix --fail ${./.}
              find ${./.} -name '*.nix' -exec nixfmt --check {} +
              touch $out
            '';
        kanata = pkgs.runCommand "kanata-check" { nativeBuildInputs = [ pkgs.kanata ]; } ''
          kanata --cfg ${./hosts/work/kanata.kbd} --check
          touch $out
        '';
        # Evaluate only: each Mac builds its own system on switch, not the other's.
        hosts = pkgs.writeText "hosts-eval" (
          builtins.unsafeDiscardStringContext (
            pkgs.lib.concatMapStringsSep "\n" (c: c.system.drvPath) (
              builtins.attrValues inputs.self.darwinConfigurations
            )
          )
        );
        kakoune = import ./home/kakoune/check.nix {
          inherit pkgs;
          hm = inputs.self.darwinConfigurations.Seaholly.config.home-manager.users.vp;
        };
      };

      darwinConfigurations.Seaholly = mkHost "seaholly" "/Users/vp/Git/nix-config";

      # Named after the hostname, so no --flake .#name needed.
      darwinConfigurations.D9PV9Y3FL7 = mkHost "work" "/Users/vp/Projects/nix-config";
    };
}
