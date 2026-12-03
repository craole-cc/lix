{
  lix,
  paths,
  pkgs,
  inputs ? {nixpkgs = pkgs;},
  src ? null,
  ...
}: let
  inherit (lix.sources.transformation) cleanSource;
  inherit (lix.sources.packages) pkgOf;

  # Resolve binaries properly using lix's pkgOf
  # Using the flake's inputs (nixpkgs) as the source
  alejandra = pkgOf {
    inputs = inputs;
    input = "nixpkgs";
    target = "alejandra";
    pkgs = pkgs;
    required = true;
  };

  rumdl = pkgOf {
    inputs = inputs;
    input = "nixpkgs";
    target = "rumdl";
    pkgs = pkgs;
    required = true;
  };

  treefmt = pkgOf {
    inputs = inputs;
    input = "nixpkgs";
    target = "treefmt";
    pkgs = pkgs;
    required = true;
  };

  alejandraBin = alejandra.exe;
  rumdlBin = rumdl.exe;
  treefmtBin = treefmt.exe;

  config = pkgs.writeText "lix-treefmt.toml" ''
    [formatter.alejandra]
    command = "${alejandraBin}"
    includes = ["*.nix"]

    [formatter.rumdl]
    command = "${rumdlBin}"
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
    exec ${treefmtBin} --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "lix-format-check" {} ''
    cp -R ${source} source
    chmod -R u+w source
    ${treefmtBin} --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
