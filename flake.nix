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

    # Evaluate the full library (assembled from ./nix)
    lix = import ./nix {
      inputs = {nixpkgs = nixpkgs;};
      lib = nixpkgs.lib;
      nixpkgsTag = "nixpkgs";
      inherit defaults;
    };

    # The assembled library is at lix.libraries.default
    # It has all categories (attrsets, sources, lists, etc.) at top level
    assembled = lix.libraries.default;
  in {
    lib = assembled;
    lix = assembled;
  };
}
