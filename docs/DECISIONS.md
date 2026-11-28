# GENESIS — Architecture Decisions

## ADR-001 — Shared spatial contract

**Status:** Accepted  
**Date:** 2026-11-28  
**Scope:** Phase 1.2 — Spatial Core

### Context

Spatial coordinate conversions were duplicated in the M002.1 world generator.
This created the risk of inconsistent grid semantics between terrain,
hydrology, river construction, and vegetation.

### Decision

`GenesisSpatial` is the shared spatial contract.

It defines:
- World origin and dimensions in X/Z.
- Grid cell counts and independent X/Z cell spacing.
- World-to-cell conversion.
- World-to-nearest-vertex conversion.
- World-to-floor-vertex conversion.
- Cell-center-to-world conversion.
- Vertex-to-world conversion.
- Spatial bounds and index validation.

### Conversion semantics

- `world_to_cell()` identifies the containing cell.
- `world_to_vertex()` identifies the nearest grid vertex.
- `world_to_vertex_floor()` identifies the grid vertex at or immediately
  below the position, preserving the legacy floor-based lookup.
- `cell_to_world_center()` returns the physical center of a cell.
- `vertex_to_world()` returns the physical position of a grid vertex.

These operations are not interchangeable.

### M002.1 integration

`main.gd` constructs the spatial contract and passes it to `WorldGenerator`.

The generator uses the contract for:
- Hydrology vertex positions.
- Terrain mesh vertex positions.
- River source and target positions.
- Vegetation sampling bounds.
- River-mask lookup for vegetation exclusion.

The existing M002.1 procedural algorithms and parameters were preserved.

### Compatibility constraints

The current M002.1 generator requires:
- A square world.
- Equal X/Z dimensions.
- Equal X/Z cell spacing.
- Matching grid counts and resolution.

`GenesisSpatial` supports anisotropic spacing, but this does not imply that
M002.1 hydrology, river construction, or terrain generation support it.

### Validation evidence

Reference configuration:
- Seed: `20261128`
- World size: `256 m`
- Resolution: `128 × 128`
- Vegetation attempts: `4200`

Original and integrated results:

| Metric | Original | Integrated |
|---|---:|---:|
| Trees | 1088 | 1088 |
| River cells | 726 | 726 |
| Terrain vertices | 16641 | 16641 |
| Terrain triangles | 32768 | 32768 |
| River mesh vertices | 2904 | 2904 |
| Terrain fingerprint | 2912703756 | 2912703756 |
| River fingerprint | 248814172 | 248814172 |
| Tree transform fingerprint | 2429029828 | 2429029828 |

Spatial tests: 25 passed, 0 failed.  
Units tests: 9 passed, 0 failed.  
Physics tests: 5 passed, 0 failed.  
Godot project startup: exit code 0.  
`git diff --check`: passed.

Fingerprints provide strong evidence of equivalence for this tested
configuration and seed; they are not a proof of equivalence for all seeds,
configurations, or platforms.

### Consequences

- Spatial coordinate semantics now have one shared implementation.
- M002.1 retains its observed output for the reference configuration.
- Future generators can reuse the spatial contract.
- Broader grid support requires separate algorithmic validation.
