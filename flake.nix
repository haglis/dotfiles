{
  description = "Cross-platform dotfiles";

  inputs = {
    # Stable channels tested for each operating system.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    nixpkgs-linux.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-python.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs = { self, nix-darwin, nixpkgs, nixpkgs-linux, nixpkgs-python, nix-homebrew, home-manager, ... }:
    let
      systems = [ "aarch64-darwin" "x86_64-linux" "aarch64-linux" ];
      linuxSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      pkgsFor = system: import
        (if nixpkgs.lib.hasSuffix "-linux" system then nixpkgs-linux else nixpkgs-python)
        { inherit system; config.allowUnfree = true; };
      mkLinuxHome = { system, username ? "jianhua.lu", homeDirectory ? "/home/${username}", modules ? [ ] }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor system;
          extraSpecialArgs.pythonPkgs = pkgsFor system;
          modules = [
            ./home.nix
            {
              home = { inherit username homeDirectory; };
              targets.genericLinux.enable = true;
              # Work servers need no host graphics-driver modifications.
              targets.genericLinux.gpu.enable = false;
              programs.bash.enable = true;
            }
          ] ++ modules;
        };
    in {
      # Also usable by machine-specific flakes with different usernames/homes.
      lib = { inherit mkLinuxHome; };
      homeConfigurations = builtins.listToAttrs (map (system: {
        name = "jianhua.lu-${system}";
        value = mkLinuxHome { inherit system; };
      }) linuxSystems);

      packages = forAllSystems (system: {
        python315 = (pkgsFor system).python315.withPackages (ps: [ ps.numpy ps.pytest ]);
      });
      devShells = forAllSystems (system: {
        python315 = (pkgsFor system).mkShell {
          packages = [ self.packages.${system}.python315 ];
        };
      });

      darwinConfigurations.mac = nix-darwin.lib.darwinSystem {
        modules = [
          ./configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          ({ pkgs, ... }: {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs.pythonPkgs = pkgsFor pkgs.stdenv.hostPlatform.system;
            home-manager.users.jianhual = {
              imports = [ ./home.nix ];
              home.username = "jianhual";
              home.homeDirectory = "/Users/jianhual";
            };
          })
        ];
      };
    };
}
