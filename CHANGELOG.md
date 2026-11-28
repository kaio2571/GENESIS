# Changelog

Notable changes to GENESIS are documented here.

## [Unreleased]

### Added
- `GenesisSpatial.world_to_vertex_floor()` for legacy floor-based grid lookup.
- Anisotropic-grid tests for independent X/Z cell spacing.
- Shared spatial contract integration in `main.gd` and `WorldGenerator`.

### Changed
- M002.1 hydrology and terrain mesh obtain grid vertex positions through
  `GenesisSpatial`.
- River construction obtains source cell centers and target positions through
  `GenesisSpatial`.
- Vegetation sampling uses spatial world bounds.
- River proximity lookup uses `world_to_vertex_floor()`.

### Compatibility
- M002.1 remains restricted to square, uniform grids.
- Existing procedural noise, seed handling, D8 drainage, river geometry,
  vegetation randomization, and generation parameters were preserved.
- Reference seed `20261128` produced matching counts and fingerprints before
  and after integration.

### Validation
- GenesisSpatial: 25 passed.
- GenesisUnits: 9 passed.
- GenesisPhysics: 5 passed.
- Headless project startup: passed.
- `git diff --check`: passed.
