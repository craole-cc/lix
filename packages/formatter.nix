{
  lix,
  paths,
  pkgs,
  src ? null,
  ...
}: let
  inherit (lix.sources.transformation) cleanSource;
  config = pkgs.writeText "lix-treefmt.toml" ''
    [formatter.alejandra]
    command = "${pkgs.alejandra}/bin/alejandra"
    includes = ["*.nix"]

    [formatter.rumdl]
    command = "${pkgs.rumdl}/bin/rumdl"
    options = ["fmt"]
    includes = ["*.md"]
  '';

  # Use the local directory (./.) as the source
  source =
    if src != null
    then src
    else cleanSource ./.;
in {
  formatter = pkgs.writeShellScriptBin "lix-format" ''
    exec ${pkgs.treefmt}/bin/treefmt --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "lix-format-check" {} ''
    cp -R ${source} source
    chmod -R u+w source
    ${pkgs.treefmt}/bin/treefmt --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
