{
  description = "lix: namespaced nixpkgs.lib with dotDots extensions";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    dots.url = "github:craole-cc/dotDots";
  };

  outputs = {self, nixpkgs, dots}: let
    # Re-export dotDots' lix
    lix = dots.lix;
  in {
    lib = lix;
    inherit lix;
  };
}
