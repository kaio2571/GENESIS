# GenesisTreeGenerator v0.2

**Status:** experimental implementation on `feature/procedural-tree-geometry-v1`; local Godot 4.7.2 validation required. The first topology run found 3,944 open edges and 11 connected components. The first isovalue-bias experiment did not reduce boundary edges and was removed. A subsequent change lowers the triangle-degeneracy cutoff to avoid dropping small valid facets; local validation is pending.  
**Scope:** continuous woody structure, deterministic branch hierarchy, and leaf-blade geometry for the temperate prototype.

## Why v0.1 was rejected

The v0.1 implementation appended independent cylinder segments into one render surface. That combined draw geometry but did not fuse the trunk/branch intersections. Its foliage was made from ellipsoidal spheres. The result did not satisfy the project's requirement for organic branching and was rejected after in-engine visual inspection.

## v0.2 geometry model

### Woody structure

The generator first builds a deterministic branch skeleton:
- one tapered trunk segment;
- five primary branches, each represented by two connected segments;
- two secondary branches per primary branch;
- parent index, stiffness and deterministic phase metadata on every segment.

The skeleton contains 21 segments. The trunk is the root (`parent_index = -1`); every child references an earlier segment. Stiffness is bounded to (0, 1].

The render mesh is not assembled from visible overlapping cylinders. Instead:
1. Each tapered segment contributes a capsule-like signed-distance function.
2. Segment fields are combined using polynomial smooth-min union.
3. The resulting scalar field is sampled on a bounded, regular 3D grid.
4. The zero isosurface is extracted using a consistent six-tetrahedra cube decomposition.
5. 6. Triangle winding is oriented from the tetrahedron's inside/outside field samples.
7. Isosurface intersections are quantized to a 10-micrometre weld tolerance and merged through an explicit shared-vertex lookup. Vertex normals are accumulated from adjacent triangle faces. The triangle-degeneracy threshold is kept near numerical zero so small but valid triangles are not discarded.

This is intended to produce one smooth, indexed wood surface in which trunk and branch junctions are geometrically fused. The closed-manifold and single-component conditions remain acceptance gates; they have not passed local validation yet. It is a deterministic implicit-surface approximation, not a full botanical growth solver.

### Foliage

The former sphere clusters are replaced with 130 deterministic leaf blades distributed through 13 crown regions. Each blade is a small tapered, ridged polygon. The foliage material is two-sided, avoiding duplicated reverse-face geometry.

The 13 regions are distribution guides, not separate spherical meshes.

## NVIDIA GPU Gems alignment

The branch skeleton follows the conceptual tree hierarchy described in NVIDIA GPU Gems 3, Chapter 6, *GPU-Generated Procedural Wind Animations for Trees*:
- trunk as hierarchy root;
- branches represented as connected segments;
- parent-child relationship;
- per-branch stiffness;
- deterministic phase variation.

The chapter's GPU wind method also requires branch origins/axes, per-vertex branch influence indices and weights, and vertex-shader deformation. v0.2 stores the branch hierarchy metadata but does **not** yet implement per-vertex influence buffers or the wind shader. Those are a separate rendering milestone.

Reference: https://developer.nvidia.com/gpugems/gpugems3/part-i-geometry/chapter-6-gpu-generated-procedural-wind-animations-trees

The NVIDIA chapter is an animation/rendering reference, not a prescription for implicit-surface tree generation. Smooth SDF union and tetrahedral isosurface extraction are our selected geometry-construction methods.

## Determinism and compatibility

- Existing `vegetation` seed domain remains unchanged.
- Tree geometry uses its own local RNG.
- Tree placement RNG calls and their order are unchanged.
- Existing `TreeTrunks` and `TreeCanopies` MultiMesh node names remain.
- Existing trunk and canopy instance transforms remain unchanged.
- No baseline file is modified.
- All instances currently share one geometry archetype per generated world; per-instance species variation is deferred.

## Performance model

- The implicit wood field is sampled and polygonized once per world generation, not once per tree. Normal generation runs on the indexed mesh rather than resampling the full distance field for every triangle vertex.
- The resulting wood and foliage meshes are shared by MultiMesh instances.
- Wood field voxel spacing is 0.055 m. Inactive grid cells are rejected before tetrahedral polygonization.
- Leaf blades are single-sided geometry rendered with a two-sided material.
- No per-leaf scene nodes are created.

The added CPU generation cost, mesh memory, GPU vertex/triangle cost, and frame time have not yet been measured on the target Intel i5-12400F / Radeon RX 5700 XT system. The previous 180 FPS observation is not evidence for v0.2 performance.

## Automated acceptance tests

The updated tests cover:
- one wood render surface;
- indexed wood vertices;
- finite, normalized wood and leaf normals;
- individual leaf-blade geometry;
- deterministic same-seed output;
- changed geometry for an alternate seed, verified by comparing vertex/index-array signatures;
- 21-segment branch hierarchy;
- valid parent references and bounded stiffness;
- world integration of indexed wood and leaf geometry;
- unchanged tree-placement transform contracts.

## Required local validation

1. Run `tests/test_genesis_tree_generator.gd`.
2. Run all regression suites, including `test_world_generation.gd` and `test_baseline_metrics.gd`.
3. Confirm SEED_V1 placement fingerprints remain unchanged.
4. Launch Godot 4.7.2 and inspect close, medium and distant views.
5. Inspect branch junctions, mesh cracks, normal seams, leaf density, ground contact and shadow artifacts.
6. Compare generation time, FPS, frame time, memory and rendered primitives under identical seed, resolution, camera and renderer settings.
7. Confirm no visual or performance regression before marking the PR ready.

## Explicit limitations

- No GPU wind shader or per-vertex branch influence weights yet.
- No species catalogue or per-tree archetype assignment.
- No full space-colonization, botanical growth, roots, bark maps, seasons, damage or pruning.
- No distance-based geometry or simulation LOD.
- No local runtime validation has been claimed by the remote authoring environment.

## Next engineering stage

After v0.2 passes host validation:
1. Add per-vertex branch influence indices and weights.
2. Implement the GPU wind deformation shader using the branch hierarchy and phase/stiffness parameters.
3. Add distance-aware geometry and simulation LOD.
4. Introduce species profiles and deterministic per-tree archetype assignment without changing placement RNG.


## V4 topology correction

The isosurface extractor now caches every edge intersection by the canonical pair of scalar-grid vertex indices. Neighboring tetrahedra and cubes therefore reuse the exact same intersection coordinate for a shared grid edge, rather than independently interpolating and attempting to weld floating-point positions afterward. This targets the sub-millimetre boundary fragments observed in V3. The closed-manifold and connected-component gates remain mandatory; this change is not considered validated until the local Godot test passes.


## V5 numerical diagnostics

V4 produced exactly the same vertex, triangle, boundary-edge and connected-component counts as V3, so canonical edge caching did not address the observed defect. V5 adds extraction counters for candidate/emitted triangles, degenerate-area and duplicate-index rejections, near-equal scalar edge interpolation, exact/near-zero grid samples, and cache hit/miss counts. It also removes the arbitrary 1e-6 denominator cutoff in edge interpolation: the midpoint fallback is now used only when the denominator is exactly zero. This is an isolated numerical correction, not yet validated on the host. The new diagnostics are intended to identify whether remaining boundary defects arise from degenerate facets, scalar samples near the isovalue, or topology/connectivity in the sampled field.


## V6 facet-preservation experiment

V5 ruled out the 1e-6 interpolation denominator fallback and near-isovalue grid samples for the observed run (zero near-equal interpolation edges, zero exact-zero samples, and zero samples within 1e-6). It recorded 31 candidate triangles rejected by the face-area threshold, alongside 39 open mesh edges. V6 lowers the rejection threshold from squared cross-product magnitude 1e-14 to 1e-24, preserving much smaller nonzero facets to test whether discarded facets caused the boundary. This is a diagnostic experiment: tiny facets may be numerically ill-conditioned, so manifold closure and component counts must be checked together. No quality claim is made before local validation.


## V6 host result and V7 connectivity diagnostics

Host validation of V6 reported 10,232 emitted triangles, zero rejected degenerate facets, zero open edges, zero non-manifold edges, and 10 connected components. The manifold-closure gate now passes; the single-component gate still fails. V7 adds per-component vertex counts and axis-aligned bounds to distinguish detached branch shells from local extraction artifacts. The geometry algorithm is unchanged in this diagnostic step.


## V8 diagnostic refinement

V7 localized the topology defect: one component contains 4,972 of 5,134 vertices; nine detached closed components contain only 14 or 26 vertices each. V8 adds each component centroid and its nearest tapered skeleton segment (including signed radial surface distance). This is diagnostic only and does not alter generation geometry. The nearest-segment metric is a correlation aid, not proof of causation, because the implicit field is a smooth union of all segments.


## V9 diagnostic refinement

V8 found that the nine small closed components have centroids inside the signed-radius estimate of their nearest skeleton segments (approximately -0.0118 m to -0.0214 m). This makes simple spatially detached branches less likely, but does not establish whether these are internal shells, narrow-neck disconnections, or extraction artifacts. V9 adds nearest-segment parent indices and endpoints so each island can be mapped to its exact branch segment. No geometry parameters or extraction behavior are changed.


## V10 — sampled-field connectivity

V9 maps every detached shell to a secondary twig segment (indices 3, 8, 12, 15, 16, 19 and 20; some segments have more than one shell). This localizes the issue to twig geometry or its sampled implicit field, not the trunk or primary limbs. V10 adds a six-neighbor connected-component count over negative scalar samples before tetrahedral polygonization. If this count is already greater than one, the sampled field itself is disconnected at the current voxel spacing; if it is one, the disconnection is introduced by polygonization or indexed mesh construction. This is diagnostic only; no radii, blend values, voxel spacing, or generated geometry are changed.


## V11 — sampled negative-region sizes

V10 found 19 six-neighbor-connected negative regions in the sampled scalar field, while polygonization emitted 10 closed mesh components. Six-neighbor connectivity is a conservative voxel diagnostic: it can split samples that touch only along edges or corners, so the count alone does not prove 19 disconnected continuous surfaces. V11 records the total negative sample count and the sample count of every six-neighbor component, sorted ascending. This distinguishes substantial twig volumes from isolated one/few-voxel fragments without changing geometry.


## V12 — resolution refinement probe

V11 reports 773 negative samples: one six-neighbor component of 748 samples, five components of two samples, one component of three samples, and twelve isolated single samples. The isolated samples are consistent with under-resolved thin twigs: the smallest skeleton radius is 0.026 m (0.052 m diameter), while the production grid spacing is approximately 0.054–0.055 m. Thus the current grid has roughly one sample interval across the thinnest twig diameter and can represent a twig as isolated sub-voxel negative samples.

V12 makes the wood voxel size an optional second argument to `build_meshes`, preserving the existing 0.055 m default for all current callers. The test suite additionally generates one diagnostic mesh at 0.0275 m target spacing (2x linear refinement, approximately 8x field samples) and prints its topology and field diagnostics. This is an experiment only: production resolution, world generation, placement RNG, and baseline fingerprints are unchanged. The host must report runtime and peak memory as well as whether the connected-component gate improves before adopting the finer grid.
