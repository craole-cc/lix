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
  inherit (lix.generators.construction) toJSON;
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
        includes = ${toJSON includes}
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

  # Statix check that fails on any diagnostics (warnings or errors)
  statixCheck = runCommand "statix-check" {nativeBuildInputs = [pkgs.statix pkgs.jq];} ''
    output=$(${pkgs.statix}/bin/statix check --format json ${source} 2>/dev/null || true)
    if echo "$output" | ${pkgs.jq}/bin/jq -e 'length > 0' >/dev/null 2>&1; then
      ${pkgs.statix}/bin/statix check ${source} >&2
      exit 1
    fi
    touch "$out"
  '';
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
  statix = statixCheck;
}
