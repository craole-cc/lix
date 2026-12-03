{
  lix,
  paths,
  pkgs,
  inputs ? {nixpkgs = pkgs;},
  src ? paths.src or null,
  projectRootFile ? "flake.nix",
  ...
}: let
  inherit (lix.attrsets.transformation) mapAttrs;
  inherit (lix.sources.transformation) cleanSource;
  inherit (lix.sources.packages) pkgsFrom;
  inherit (lix.generators.construction) toJSON;
  inherit (pkgs) runCommand writeShellScriptBin writeShellApplication;

  #~@ Custom flint scripts (format + lint in one pass with iterative fixing)
  flintNix = writeShellApplication {
    name = "flint-nix";
    runtimeInputs = with pkgs; [coreutils diffutils findutils gnused alejandra fd statix];
    text = builtins.readFile (paths.src + "/scripts/flint-nix");
  };

  flintSh = writeShellApplication {
    name = "flint-sh";
    runtimeInputs = with pkgs; [
      coreutils
      diffutils
      findutils
      gnused
      gnupatch
      mawk
      ripgrep
      sd
      shellcheck
      shfmt
      fd
    ];
    text = builtins.readFile (paths.src + "/scripts/flint-sh");
  };

  tools = {
    rumdl = {
      source = "nixpkgs";
      options = ["fmt"];
      includes = ["*.md"];
    };
    tombi = {
      source = "nixpkgs";
      options = ["fmt"];
      includes = ["*.toml"];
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
          else "options = ${toJSON {} options}";
      in ''
        [formatter.${name}]
        command = "${binaries.${name}}"
        ${optionsStr}
        includes = ${toJSON {} includes}
      '';
  in
    pkgs.writeText "lix-treefmt.toml" ''
      [formatter.flint-nix]
      command = "${flintNix}/bin/flint-nix"
      includes = ["*.nix"]
      options = []

      [formatter.flint-sh]
      command = "${flintSh}/bin/flint-sh"
      includes = ["*.sh", "*.bash", "*.ksh", "*.bats"]
      options = []

      ${(mkConfig "rumdl")}
      ${(mkConfig "tombi")}
    '';

  # Use the local directory (./.) as the source
  source =
    if src != null
    then src
    else cleanSource ./.;

  # Statix check that fails on any diagnostics (warnings or errors)
  # flint-nix already runs statix fix, this catches remaining issues
  statixCheck = runCommand "statix-check" {nativeBuildInputs = [pkgs.statix pkgs.jq];} ''
    output=$(${pkgs.statix}/bin/statix check --format json ${source} 2>/dev/null || true)
    if echo "$output" | ${pkgs.jq}/bin/jq -e 'length > 0' >/dev/null 2>&1; then
      ${pkgs.statix}/bin/statix check ${source} >&2
      exit 1
    fi
    touch "$out"
  '';

  # ShellCheck check for shell scripts
  shellcheckCheck = runCommand "shellcheck-check" {nativeBuildInputs = [pkgs.shellcheck];} ''
    find ${source} -type f \( -name "*.sh" -o -name "*.bash" -o -name "*.ksh" -o -name "*.bats" \) | while read f; do
      ${pkgs.shellcheck}/bin/shellcheck "$f" || exit 1
    done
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
  shellcheck = shellcheckCheck;
}
