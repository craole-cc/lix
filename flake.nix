{
  description = "lix: namespaced nixpkgs.lib with dotDots extensions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    treefmt = {
      repo = "treefmt-nix";
      owner = "numtide";
      type = "github";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    treefmt,
  }: let
    # Defaults that the lix library expects
    defaults = {
      inputs = {
        config = {
          allowUnfree = true;
          allowBroken = false;
        };
        core = {
          attrs = "legacyPackages";
          names = ["nixpkgs" "nixpkgs-stable" "nixpkgs-unstable"];
        };
        home = {
          attrs = "packages";
          names = [];
        };
      };
    };

    # Internal: evaluate lix with given nixpkgs/lib
    evalLix = {nixpkgs, ...}:
      (import ./nix {
        inherit nixpkgs;
        inherit (nixpkgs) lib;
        nixpkgsTag = "nixpkgs";
        inherit defaults;
      }).libraries.default;

    # Per-system packages
    pkgsFor = system: nixpkgs.legacyPackages."${system}";

    # Package sets
    packagesFor = {
      system,
      pkgs ? pkgsFor system,
      ...
    }: let
      resolved = {
        lix = evalLix {
          inherit nixpkgs;
          inherit (pkgs) lib;
        };
        pkgs = pkgs // {inherit (resolved) lix;};
      };
    in
      import ./packages ({
          inherit pkgs system;
          pkgs' = resolved.pkgs;
          paths = {src = self;};
        }
        // {
          inherit (resolved) lix;
          inputs = {
            nixpkgs = pkgs;
            inherit treefmt;
          };
        });

    # Base library using flake's own nixpkgs
    baseLib = evalLix {
      inherit nixpkgs;
      inherit (nixpkgs) lib;
    };

    # mkLib: fold additional lib extensions into the base library
    # Accepts optional nixpkgs and lib from consumer, defaults to flake's own
    mkLib = {
      nixpkgs ? nixpkgs,
      lib ? nixpkgs.lib,
      extraLibs ? [],
    }: let
      composed =
        builtins.foldl' (l: ext: l // ext)
        (evalLix {inherit nixpkgs lib;})
        extraLibs;
    in
      composed // {inherit mkLib;};

    # Supported systems
    supportedSystems = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];

    forAllSystems = {systems ? supportedSystems}: nixpkgs.lib.genAttrs systems;
    build = forAllSystems {};
  in {
    lib = baseLib // {inherit mkLib;};

    # Code Quality - match piia structure
    checks = build (system: let
      pkgs = packagesFor {inherit system;};
    in {
      default = pkgs.checks;
      inherit (pkgs) formatter statix;
    });
    formatter = build (system: (packagesFor {inherit system;}).formatter);
  };
}
