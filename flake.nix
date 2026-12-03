{
  description = "lix: namespaced nixpkgs.lib with dotDots extensions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = {self, nixpkgs}: let
    # Defaults that the lix library expects
    defaults = {
      inputs = {
        config = {allowUnfree = true; allowBroken = false;};
        core = {attrs = "legacyPackages"; names = ["nixpkgs" "nixpkgs-stable" "nixpkgs-unstable"];};
        home = {attrs = "packages"; names = [];};
      };
    };

    # Internal: evaluate lix with given nixpkgs/lib
    evalLix = {nixpkgs, lib}: (import ./nix {
      inherit nixpkgs lib;
      nixpkgsTag = "nixpkgs";
      inherit defaults;
    }).libraries.default;

    # Base library using flake's own nixpkgs
    baseLib = evalLix {inherit nixpkgs; lib = nixpkgs.lib;};

    # mkLib: fold additional lib extensions into the base library
    # Accepts optional nixpkgs and lib from consumer, defaults to flake's own
    mkLib = {nixpkgs ? nixpkgs, lib ? nixpkgs.lib, extraLibs ? []}:
      let
        composed = builtins.foldl' (l: ext: l // ext)
          (evalLix {inherit nixpkgs lib;})
          extraLibs;
      in
        composed // {inherit mkLib;};
  in {
    lib = baseLib // {inherit mkLib;};
  };
}
