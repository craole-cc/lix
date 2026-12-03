{lib, ...}: let
  __exports = {
    namespaced = {
      inherit mkTreefmt mkFormatter mkChecker;
    };
    flattened = {} // mkTreefmt // mkFormatter // mkChecker // {};
  };

  inherit (lib) packages;

  mkTreefmt = import ../packages/formatting.nix {inherit lib packages;};
in
  if false # This will be overridden by the library's flatten logic
  then __exports.flattened
  else __exports.namespaced
