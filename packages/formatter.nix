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
  inherit (lix.attrsets.transformation) mapAttrs;
  inherit (lix.sources.transformation) cleanSource;
  inherit (lix.sources.packages) pkgsFrom;
  inherit (pkgs) runCommand writeShellScriptBin lib;

  tools = {
    alejandra = {
      source = "nixpkgs";
      options = [];
      includes = ["*.nix"];
    };
    rumdl = {
      source = "nixpkgs";
      options = ["fmt"];
      includes = ["*.md"];
    };
    treefmt = {
      source = "treefmt";
    };
  };

  resolved = pkgsFrom {
    inherit inputs pkgs;
    sources = mapAttrs (_: tool: tool.source) tools;
    required = true;
  };
  inherit (resolved) binaries;
  inherit (binaries) treefmt;

  config = let
    mkConfig = name:
      with tools.${name}; let
        optionsStr =
          if options == []
          then ""
          else "options = ${lib.toJSON options}";
      in ''
        [formatter.${name}]
        command = "${binaries.${name}}"
        ${optionsStr}
        includes = ${lib.toJSON includes}
      '';
  in
    pkgs.writeText "lix-treefmt.toml" ''
      ${(mkConfig "alejandra")}
      ${(mkConfig "rumdl")}
    '';

  # Use the local directory (./.) as the source
  source =
    if src != null
    then src
    else cleanSource ./.;
in {
  formatter = writeShellScriptBin "lix-format" ''
    exec ${treefmt} \
      --tree-root-file ${projectRootFile} \
      --config-file ${config} \
      "$@"
  '';
  checks = runCommand "lix-format-check" {} ''
    # Copy the entire source including flake.nix
    cp -R ${source} source
    chmod -R u+w source
    cd source
    ${treefmt} \
      --tree-root-file ${projectRootFile} \
      --config-file ${config} \
      --ci
    touch "$out"
  '';
}
