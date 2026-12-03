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

    # Evaluate the full lix module, which returns the assembled library at .libraries.default
    lixModule = import ./nix {
      inputs = {nixpkgs = nixpkgs;};
      lib = nixpkgs.lib;
      nixpkgsTag = "nixpkgs";
      inherit defaults;
    };

    # Base assembled library (has attrsets, sources, lists, etc. at top level)
    baseLib = lixModule.libraries.default;

    # mkLib: fold additional lib extensions into the base library
    # Available as lib.mkLib or inputs.lix.lib.mkLib
    libWithMkLib = baseLib // {
      mkLib = {extraLibs ? []}:
        builtins.foldl' (lib: ext: lib // ext) baseLib extraLibs;
    };
  in {
    lib = libWithMkLib;
  };
}
