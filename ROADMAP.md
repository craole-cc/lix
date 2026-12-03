# lix Roadmap

## Current Status (v0.1)

- [x] Standalone flake with `./nix` library extracted from dotDots
- [x] Outputs `lib` (assembled library with all categories: attrsets, sources, lists, modules, options, strings, filesystem, types, etc.)
- [x] `lib.mkLib {nixpkgs?, lib?, extraLibs?}` for composing with consumer nixpkgs and extra lib extensions (home-manager, treefmt, etc.)
- [x] Consumed by piia via `inputs.lix.lib`

---

## Immediate: Enable `rootAliases` (default = true)

### Problem

- `nix/_/assemble.nix` supports `allowAliases` → exposes `__rootAliases` (flattened top-level aliases)
- Historically causes **infinite recursion**: alias resolution walks library recursively; aliases point back into library being built
- Currently disabled via `allowAliases = false` in flake defaults

### Files to Investigate

- `nix/_/assemble.nix` — collision handling, `__rootAliases` construction
- `nix/_/default.nix` — where `allowAliases` flows from settings into assembler
- `nix/_/scan.nix` — module discovery (may affect what gets aliased)

### Design Options

1. **Lazy aliases**: Wrap aliases in thunks evaluated on first access (Nix doesn't have native thunks, but `lib.lazy` or `builtins.thunk` patterns exist)
2. **Two-phase assembly**: Build core lib first (no aliases), then overlay aliases as non-recursive attrset
3. **Visited-set guard**: Track recursion depth in alias resolution, error on cycles
4. **Explicit allowlist**: Only alias known-safe categories (modules, options), skip recursive ones (attrsets, lists)

### Success Criteria

- `allowAliases = true` in flake defaults
- `lib.mkIf`, `lib.mapAttrs`, `lib.attrNames`, etc. work at top level
- No infinite recursion on `nix flake check` or consumer evaluation
- Aliases don't shadow core library functions

---

## Short-term

### Library Polish

- [ ] Document all exported categories in README
- [ ] Add `lib.version` / `lib.revision` for debugging
- [ ] Consider `lib.lite` variant (core categories only, no applications/hardware/styles)

### Testing

- [ ] Add unit tests for `mkLib` composition
- [ ] Test with home-manager lib, treefmt lib, nixpkgs lib
- [ ] Verify no attribute collisions in composed lib

### Distribution

- [ ] Publish to flakehub / nixpkgs registry
- [ ] Add `nixpkgs` overlay output for easy `pkgs.lix` access

---

## Medium-term

### dotDots Migration

- [ ] Update dotDots to use `lix` as flake input instead of local `Libraries/nix/`
- [ ] Remove dotDots' `Libraries/nix/` (or make it a fallback)
- [ ] Ensure dotDots' custom extensions (applications, hardware, styles, themes) still work via `mkLib {extraLibs = [dotsCustomLib];}`

### Ecosystem

- [ ] Create `lix-packages` repo for reusable package overlays (like `lix.sources.packages`)
- [ ] Hermes agent integration (lix already has `tools/hermes.nix`)
- [ ] LSP/IDE integration for Nix (lix.types.schema, lix.options)

---

## Long-term / Ideas

- **lix as language server backend**: Schema-aware completion for Nix
- **Cross-language**: The `lix` concept (namespaced stdlib with extensions) could apply to Python, TypeScript, etc.
- **Binary cache**: Host pre-built lix lib derivations

---

## Blockers / Risks

| Risk | Mitigation |
|------|------------|
| Infinite recursion in aliases | Two-phase assembly or lazy thunks |
| Attribute collisions in `mkLib` | Namespace extraLibs under `lib.ext.<name>` option |
| Nix version compatibility | Pin nixpkgs, test on stable + unstable |
| dotDots migration effort | Incremental: add lix as input first, then migrate modules |

---

## Contributing

1. Pick an item from **Immediate** or **Short-term**
2. Create a branch, implement, test with `nix flake check`
3. Open PR with clear description of what changed and why
