{
  description = "lix: namespaced nixpkgs.lib with dotDots extensions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = {self, nixpkgs}: let
    # Local lix library from ./nix
    lix = import ./nix {
      inputs = {nixpkgs = nixpkgs;};
      lib = nixpkgs.lib;
      nixpkgsTag = "nixpkgs";
    };
  in {
    lib = lix;
    inherit lix;
  };
}
