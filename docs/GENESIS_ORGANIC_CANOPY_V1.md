# Genesis Organic Canopy v1 — Architecture and Acceptance

**Status:** experimental prototype; host Godot validation and visual acceptance pending.  
**Branch:** `feature/organic-canopy-and-agent-protocol`  
**Scope:** visual foliage representation for the temperate tree prototype. This is a game-oriented approximation, not a botanical growth model.

## Design decision

Replace individual leaf blades as the primary canopy mass with nine overlapping, deformed parametric volumes. Each volume is a low-frequency irregular ellipsoid generated from a deterministic seed. Centers are influenced by terminal branch positions; dimensions, phase, and color variation are controlled by the local canopy RNG.

The geometry uses a latitude/longitude surface grid. A deterministic trigonometric displacement modifies the radial distance:
`r'=r(1+0.105B+0.045M+0.018F)`,
where `B`, `M`, and `F` are broad-, medium-, and fine-frequency directional terms. The chosen coefficients are initial artistic parameters, not biological constants.

## Responsibilities

- `GenesisTreeGenerator`: existing trunk/branch generation and world-facing mesh contract.
- `GenesisOrganicCanopy`: visual canopy volumes and deterministic surface construction.
- Ecological growth, competition, species physiology, and mortality remain future Phase 4 systems.
- Rendering materials, shadows, and distance LOD remain presentation/runtime concerns.

## Determinism and compatibility

- The canopy uses a local RNG derived from the tree seed; it does not consume or reorder world-placement RNG calls.
- Existing `foliage_clusters` output key is preserved for caller compatibility.
- Existing tree placement transforms and MultiMesh node contracts are not intentionally changed.
- No baseline is regenerated or overwritten.

## Acceptance gates

1. Same seed yields byte-equivalent surface arrays within the same Godot/runtime version.
2. Alternate seed changes canopy geometry.
3. One foliage render surface is emitted.
4. All vertices and normals are finite; normals are normalized.
5. Canopy bounds overlap the woody crown and do not create isolated floating clumps.
6. Close, medium, and distant in-engine inspection confirms a readable irregular silhouette.
7. Compare generation time, vertex/triangle count, memory, frame time, and draw calls with the leaf-blade version under identical conditions.
8. Existing tree and world-generation regression suites pass.

## Reproducible host validation

The test scripts are stored at the repository root (`tests/`), outside the Godot project root (`project/`). Therefore, `--script tests/...` is resolved as `res://tests/...` and fails with `File not found`. Run the scripts by absolute filesystem path while keeping `--path project` so their `res://` preloads resolve against the actual Godot project:

```bash
cd /path/to/GENESIS
godot --headless --path project --script "$PWD/tests/test_genesis_organic_canopy.gd"
godot --headless --path project --script "$PWD/tests/test_genesis_tree_generator.gd"
```

Run the editor only after both headless scripts parse and execute. A crash after a script parse error is not evidence of a canopy rendering defect; first remove the parse error, then repeat editor startup independently and capture its fresh log.

## Known limitations

- The current prototype uses overlapping closed volumes rather than a fused watertight canopy. This intentionally keeps the first iteration simple; visual seams and excessive blob appearance must be assessed in-engine.
- The generated vertex colors require a compatible material/shader configuration to be visible.
- No species profiles, seasonal variation, growth simulation, wind deformation, or LOD is implemented here.
- Remote authoring cannot establish host Godot execution or visual quality. Those gates remain pending until executed on the target machine.

## Next work

Audit the actual scene material path, verify the foliage material consumes vertex colors, run the new canopy test and all dependent regressions, then adjust volume placement/deformation based on captured close/mid/far views. Do not mark the visual acceptance gate passed from mesh tests alone.
