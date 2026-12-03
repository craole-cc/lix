{
  lix,
  paths,
  pkgs,
  inputs ? {nixpkgs = pkgs;},
  src ? null,
  ...
}: let
  inherit (lix.sources.transformation) cleanSource;
  inherit (lix.sources.packages) pkgsFrom;

  # Resolve multiple packages from nixpkgs using pkgsFrom
  formatterPkgs = pkgsFrom {
    inputs = inputs;
    sources = {
      alejandra = "nixpkgs";
      rumdl = "nixpkgs";
      treefmt = "nixpkgs";
    };
    pkgs = pkgs;
    required = true;
  };

  alejandraBin = formatterPkgs.records.alejandra.exe;
  rumdlBin = formatterPkgs.records.rumdl.exe;
  treefmtBin = formatterPkgs.records.treefmt.exe;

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
