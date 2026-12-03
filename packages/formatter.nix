{
  lix,
  paths,
  pkgs,
  inputs ? {nixpkgs = pkgs;},
  src ? paths.src or null,
  variant ? {},
  projectRootFile ? "flake.nix",
  ...
}: let
  inherit (lix.sources.transformation) cleanSource;
  inherit (lix.sources.packages) pkgsFrom;

  # Resolve multiple packages from nixpkgs using pkgsFrom
  tools = pkgsFrom {
    inherit inputs pkgs;
    sources = {
      alejandra = "nixpkgs";
      rumdl = "nixpkgs";
      treefmt = "nixpkgs";
    };
    required = true;
  };
  inherit (tools) binaries;

  config = pkgs.writeText "lix-treefmt.toml" ''
    [formatter.alejandra]
    command = "${binaries.alejandra}"
    includes = ["*.nix"]

    [formatter.rumdl]
    command = "${binaries.rumdl}"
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
    exec ${binaries.treefmt} --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "lix-format-check" {} ''
    cp -R ${source} source
    chmod -R u+w source
    ${binaries.treefmt} --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
