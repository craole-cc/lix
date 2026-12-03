{
  description = "lix: namespaced nixpkgs.lib with dotDots extensions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    dots.url = "github:craole-cc/dotDots";
  };

  outputs = {self, nixpkgs, dots}: let
    # Re-export dotDots' lix
    lix = dots.lix;
  in
    {
      lib = lix;
      inherit lix;
      devShells = {
        x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.mkShell {
          name = "lix-dev";
          buildInputs = with nixpkgs.legacyPackages.x86_64-linux; [nix];
        };
        aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.mkShell {
          name = "lix-dev";
          buildInputs = with nixpkgs.legacyPackages.aarch64-darwin; [nix];
        };
      };
    };
}