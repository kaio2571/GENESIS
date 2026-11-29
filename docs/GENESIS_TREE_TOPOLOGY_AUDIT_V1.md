# GenesisTreeGenerator — Topology Audit v1

**Status:** diagnostic implementation; local Godot execution pending.  
**Branch:** feature/tree-topology-audit-v1  
**Base:** feature/organic-canopy-and-agent-protocol at 2662e6b4e97992f4e7c03e646117c9d8c242f0c7.

## 1. Scope

Investigate why the implicit wood field produces a closed mesh with multiple connected components. This audit does not change production voxel spacing, branch skeleton, radii, smooth-min blend, bounds, canopy geometry, world placement, or baseline data.

## 2. Observed evidence

The user-run sweep on Godot 4.7.2 tested five seeds and three voxel spacings (15 cases). Every case reported one 26-neighbor-connected set of negative samples, zero open edges and zero non-manifold edges, while only 2/15 meshes had one connected surface component. The original production spacing is 0.055 m; it must not be changed based on this diagnostic alone.

This evidence does **not** prove that the piecewise-linear scalar field has one connected negative region. A 26-neighbor voxel graph includes corner contacts that may not be edges in the selected tetrahedral complex.

## 3. Research basis

### 3.1 Classical marching tetrahedra

The classic method extracts the zero set of the piecewise-linear interpolant over a tetrahedralization. A tetrahedron contributes no patch, one triangle, or a quadrilateral split into two triangles. Shared triangular faces must have matching triangulations. The topology is dependent on the tetrahedralization and its diagonals.

Reference: Akio Doi and Akio Koide, “An Efficient Method of Triangulating Equi-Valued Surfaces by Using Tetrahedral Cells,” IEICE Transactions on Information and Systems, E74-D(1), 1991. Explanatory algorithm and correctness discussion: https://algorithm.tamnd.com/marching-tetrahedra/ and https://guangyancai.github.io/isoext/marching_tetrahedra.html.

### 3.2 Limits of the classic one-crossing model

The 2026 Subgrid Marching Tetrahedra work explains that classic marching assumes at most one surface intersection per tetrahedral edge and at most one patch per tetrahedron. Fine features below the grid scale can therefore be lost or topologically misrepresented. This is a possible future alternative, not evidence that it is needed for the current defect.

Reference: Hossein Baktash, Mark Gillespie, Keenan Crane, “Subgrid Marching Tetrahedra,” ACM Transactions on Graphics 45(4), 2026, DOI: https://doi.org/10.1145/3811358. Project page: https://www.cs.cmu.edu/~kmcrane/Projects/SubgridMarching/.

No third-party implementation code was copied into GENESIS.

## 4. Diagnostic architecture

The production generator now reports two distinct concepts:

1. negative_field_connectivity: voxel-neighbor counts (6, 18, 26), retained for comparison only.
2. negative_tetrahedral_connectivity: connected components of negative lattice samples using the exact six tetrahedra defined in TETRAHEDRA. Negative vertices are joined only when they occur in the same tetrahedron; this models connectivity in the selected piecewise-linear tetrahedral complex more faithfully than generic 26-neighbor adjacency.

The probe additionally prints:
- exact-zero sample count;
- candidate/emitted triangles;
- degenerate-area and duplicate-index rejections;
- interpolation-cache hits/misses;
- tetrahedral component sizes.

The diagnostic is observational. It does not alter the generated mesh.

## 5. Synthetic contract tests

tests/test_wood_tetrahedral_connectivity.gd checks:
- two negative cube corners that touch only diagonally are one 26-neighbor voxel component but two components in this tetrahedralization;
- negative samples on an actual tetrahedral edge form one component;
- negative vertices inside one tetrahedron form one component.

These tests validate the diagnostic contract, not the full tree mesh.

## 6. Acceptance gates

### Gate A — Diagnostic correctness
- Synthetic connectivity tests pass.
- Tetrahedral component count is reproducible for identical inputs.
- Negative sample totals match the existing field diagnostic.
- No production geometry parameter changes.

### Gate B — Root-cause localization
- Compare tetrahedral negative components with mesh surface components for all 15 seed/resolution cases.
- Inspect exact-zero counts and polygonization rejection/cache counters.
- If tetrahedral field components are one while mesh components exceed one, audit polygonization, intersection identity, vertex welding, and surface adjacency.
- If both counts exceed one and correlate, inspect the scalar field/skeleton junctions rather than changing extraction first.

### Gate C — Regression
- Run the dedicated synthetic test.
- Run tests/test_genesis_tree_generator.gd.
- Run the 15-case resolution/seed probe.
- Run all existing project test scripts and headless startup.
- Preserve tests/BASELINE_SEED_V1.* and project/project.godot.
- Record actual command, Godot version, exit code, and log path.

A failing legacy tree test remains a failure. A diagnostic test passing is not a substitute for mesh acceptance.

## 7. Current limitations

- The new tests have not yet been executed in the user's Godot 4.7.2 runtime.
- The tetrahedral connectivity diagnostic is a discrete topological diagnostic; it does not prove smooth-field topology or surface manifoldness.
- Exact-zero samples require separate treatment because the standard marching-tetrahedra correctness argument assumes no sample equals the isovalue.
- No visual inspection or performance benchmark is included in this audit.
- No production geometry fix is selected until the 15-case diagnostic is observed.

## 8. Reproduction

~~~bash
godot --headless --path project --script "$PWD/tests/test_wood_tetrahedral_connectivity.gd"
godot --headless --path project --script "$PWD/tests/probe_wood_resolution_seeds.gd"
godot --headless --path project --script "$PWD/tests/test_genesis_tree_generator.gd"
~~~
