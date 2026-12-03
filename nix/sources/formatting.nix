{
  _,
  _default,
  ...
}: {
  mkTreefmt = {pkgs, ...}: {
    check = pkgs.runCommand "treefmt-check" {} ''
      ${pkgs.treefmt}/bin/treefmt --tree-root-file flake.nix --ci
      touch "$out"
    '';
    formatter = pkgs.writeShellScriptBin "treefmt" ''
      exec ${pkgs.treefmt}/bin/treefmt "$@"
    '';
  };
  mkFormatter = {pkgs, ...}: let
    t = {inherit (pkgs) writeShellScriptBin treefmt;};
  in {
    formatter = {x86_64-linux = t.treefmt;};
    check = t.treefmt;
  };
  mkChecker = {self, ...}: self;
}
