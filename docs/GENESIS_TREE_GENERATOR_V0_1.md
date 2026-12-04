# GenesisTreeGenerator v0.1

**Status:** Superseded by `GENESIS_TREE_GENERATOR_V0_2.md`; retained as a historical record of the rejected prototype.  
**Scope:** procedural trunk, branch and foliage-cluster geometry for the current temperate prototype.

## Historical motivation

The previous renderer represented every tree with one low-segment cylinder and one low-poly sphere. This was inexpensive, but produced repeated lollipop-like silhouettes and no visible branch hierarchy.

The new generator builds shared meshes once per world generation and continues to render the forest with two `MultiMeshInstance3D` batches:
- `TreeTrunks`: trunk plus primary and secondary branch segments.
- `TreeCanopies`: multiple low-poly foliage clusters rather than one spherical crown.

This keeps the existing tree placement, per-tree root transforms, seed domain and batching model unchanged.

## Generation model

`GenesisTreeGenerator.build_meshes(seed_value)` returns:
- `trunk_and_branches`: one combined mesh containing a tapered trunk, five primary branches, and two secondary branches per primary branch.
- `foliage_clusters`: thirteen ellipsoidal low-poly leaf clusters distributed around a crown envelope.
- Structural counts for tests and diagnostics.

Branch segments are constructed from tapered cylinder meshes aligned between generated endpoints. Foliage cluster position, orientation and dimensions are seeded deterministically.

The current implementation is a deterministic procedural geometry grammar. It is **not yet** a complete space-colonization solver, botanical growth simulation, species catalogue, or biologically calibrated tree model. Those require explicit species profiles and ecological inputs.

## Determinism and compatibility

- The existing `vegetation` seed domain is retained.
- A separate local RNG inside `GenesisTreeGenerator` controls mesh geometry.
- The placement RNG sequence in `WorldGenerator._populate_trees()` is not advanced or reordered.
- Existing tree root transforms are preserved, so the established transform fingerprints are expected to remain unchanged.
- Existing `TreeTrunks` and `TreeCanopies` node names remain available.
- Both components remain MultiMesh batches; no per-leaf scene nodes are created.

The expectation about unchanged fingerprints must be confirmed by the local regression suite. No baseline file is modified by this change.

## Rendering and performance

The implementation creates two shared meshes, then instances them across the forest. It does not create an independent mesh resource for each tree.

The mesh geometry is more detailed than the previous cylinder/sphere pair. Its actual frame-time and memory cost must be measured on the target RX 5700 XT system. The previous 180 FPS observation is not a benchmark baseline for this new geometry.

## Validation

New tests:
- `tests/test_genesis_tree_generator.gd`: mesh existence, non-empty geometry, structural counts, same-seed reproducibility, and alternate-seed variation.
- `tests/test_world_generation.gd`: verifies that generated trunk/branch and foliage meshes are integrated into the world.

Required local checks before acceptance:
1. Run the new tree-generator suite.
2. Run all eight existing suites plus the new suite.
3. Verify SEED_V1 transform fingerprints remain unchanged.
4. Launch the project in Godot and inspect close, medium and distant views.
5. Record FPS, frame time, generation time, memory and render primitives against the previous version under the same resolution, seed, camera and renderer.
6. Inspect branch intersections, crown gaps, ground contact and shadow artifacts.

## Known limitations

- All trees currently share one procedural mesh shape per world; individual root scale still varies.
- No species-specific profiles, leaf blades, bark texture, seasonal color, wind animation, damage, growth, pruning, or root geometry.
- No distance-based tree LOD has been introduced.
- The current branch grammar is intentionally bounded and lightweight.
- Visual quality and performance are not yet approved until tested in the local Godot runtime.

## Next evolution

1. Add a small species-profile catalogue with distinct crown envelopes and branch parameters.
2. Add deterministic per-tree archetype assignment without changing the placement RNG contract.
3. Add distance-aware geometry tiers after profiling.
4. Add GPU wind deformation through a shader, based on a shared wind field.
5. Introduce space-colonization growth only when a measured gameplay or visual requirement justifies its generation cost.
