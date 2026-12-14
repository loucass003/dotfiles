{
  description = "NixOS configuration";

  inputs = {
    self.submodules = true;
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-25.05";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    affinity-nix.url = "github:mrshmllow/affinity-nix";

    wivrn-solarxr-rewrite = {
      url = "github:WiVRn/WiVRn/sapphire/solarxr-rewrite";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-code.url = "github:sadjow/claude-code-nix";

    llm-agents.url = "github:numtide/llm-agents.nix";

    lmstudio = {
      url = "github:Daaboulex/lmstudio-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sapphiree = {
      url = "git+https://codeberg.org/sapphiree/flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    figma-desktop = {
      url = "github:NAXLAB/figma-desktop-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    graphify = {
      url = "path:./pkgs/graphify";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kicad-mcp = {
      url = "path:./pkgs/kicad-mcp";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    unity-cli = {
      url = "path:./pkgs/unity-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    solidcraft = {
      url = "github:tangency-labs/solidcraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      home-manager,
      ...
    }@inputs:
    let
      mkPkgsStable =
        system:
        import nixpkgs-stable {
          inherit system;
          config.allowUnfree = true;
        };

      mkNixosConfiguration =
        {
          system ? "x86_64-linux",
          hostname,
          modules,
        }:
        let
          pkgs-stable = mkPkgsStable system;
          specialArgs = { inherit inputs hostname pkgs-stable; };
        in
        nixpkgs.lib.nixosSystem {
          inherit system specialArgs;
          modules = [
            {
              nixpkgs.config.allowUnfree = true;
              # Ventoy is flagged insecure for shipping prebuilt binary blobs
              # (nixpkgs#404663). Match by name so version bumps keep working.
              nixpkgs.config.allowInsecurePredicate =
                pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "ventoy" ];
            }
            inputs.sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "hm-backup";
              home-manager.extraSpecialArgs = specialArgs;
            }
          ]
          ++ modules;
        };
    in
    {
      nixosConfigurations.desktop = mkNixosConfiguration {
        hostname = "llelievr-desktop";
        modules = [
          ./hardware/desktop/default.nix
          { home-manager.users.llelievr = import ./hardware/home/llelievr/default.nix; }
        ];
      };

      nixosConfigurations.laptop = mkNixosConfiguration {
        hostname = "llelievr-fw";
        modules = [
          inputs.nixos-hardware.nixosModules.framework-16-amd-ai-300-series
          ./hardware/laptop/default.nix
          { home-manager.users.llelievr = import ./hardware/home/llelievr/default.nix; }
        ];
      };
    };
}
