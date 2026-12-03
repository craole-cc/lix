{
  lib,
  flatten ? false,
  ...
}: let
  __exports = {
    namespaced = {
      inherit
        access
        aggregation
        construction
        predicates
        selection
        transformation
        ;
    };
    flattened = access // aggregation // construction // predicates // selection // transformation;
  };

  inherit (lib) generators;

  access = {
  };

  aggregation = {
  };

  construction = {
    inherit
      (generators)
      toJSON
      toYAML
      toINI
      toDhall
      toPlist
      toLua
      toPretty
      toKeyValue
      mkKeyValueDefault
      mkValueStringDefault
      toDconfINI
      toGitINI
      mkDconfKeyValue
      withRecursion
      ;
  };

  transformation = {
  };

  selection = {
  };

  predicates = {
  };
in
  if flatten
  then __exports.namespaced // __exports.flattened
  else __exports.namespaced
