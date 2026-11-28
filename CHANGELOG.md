# Changelog

Notable changes to GENESIS are documented here.

## [Unreleased]

### Added
- `GenesisTreeGenerator` v0.1: deterministic tapered trunk, branching structure, and clustered foliage meshes.
- Procedural tree geometry regression tests and world-generation integration assertions.

### Changed
- `WorldGenerator` retains the existing deterministic tree placement and MultiMesh batches while replacing the cylinder/sphere tree geometry.
- Existing tree node names and captured root transforms remain compatible.

### Validation status
- Automated and in-engine validation pending on the local Godot 4.7.2 runtime.
- Existing SEED_V1 baseline files were not modified.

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
- Historical M002.1 reference seed `20261128` retained matching counts and fingerprints across the Phase 1.2 spatial integration. This comparison predates the independent `SEED_V1` algorithm.

### Validation
- GenesisSpatial: 25 passed.
- GenesisUnits: 9 passed.
- GenesisPhysics: 5 passed.
- Headless project startup: passed.
- `git diff --check`: passed.

## Processo de desenvolvimento — Pipeline de Execução Contínua

- Formalizado o PEC como procedimento obrigatório de desenvolvimento.
- Estabelecida a execução orquestrada de inspeção, implementação, validação, correção e avanço automático.
- Padronizada a saída dos testes para apresentar falhas e relatório consolidado, sem despejar aprovações individuais.
- Definidos limites de correção, critérios de interrupção e proteção contra alterações destrutivas.
- Mantida a autorização explícita para commits, pushes e publicações.

## Fase 3 — GenesisEnvironment v0.1

### Added
- Inicialização ambiental com campo de temperatura em Kelvin.
- Gradiente térmico vertical configurável.
- Forçamento uniforme de precipitação com conversão SI.
- Metadados de schema e proveniência ambiental.
- Integração do estado ambiental ao resultado de `WorldGenerator`.
- Retenção do estado ambiental em `main.gd`.
- Testes unitários e de integração do estado ambiental.

### Changed
- Terreno, leito fluvial e campo ambiental compartilham a mesma superfície
  final entalhada, evitando recálculo divergente da elevação.

### Validation
- Oito suítes: 197 aprovados, 0 falhas.
- Inicialização headless: aprovada.
- `git diff --check`: aprovado.

### Documentation
- `docs/GENESIS_ENVIRONMENT_V0_1.md`
- ADR-004 em `docs/DECISIONS.md`

### Limitations
- A versão 0.1 não simula meteorologia, umidade do solo, umidade relativa,
  vento, radiação ou evolução temporal.
