# Changelog

Notable changes to GENESIS are documented here.

## [Unreleased]

### Added
- Added tetrahedral-complex connectivity diagnostics alongside 6/18/26 voxel-neighbor diagnostics.
- Added a synthetic test for diagonal-only voxel contact versus actual tetrahedral-edge connectivity.
- Extended the wood-resolution probe with tetrahedral components, exact-zero samples and polygonization counters.
- Documented the tree topology investigation, research basis and acceptance gates in docs/GENESIS_TREE_TOPOLOGY_AUDIT_V1.md.

### Validation status
- Source changes are published on feature/tree-topology-audit-v1.
- Local Godot execution is pending; no new test pass is claimed.

### Added
- `GenesisTreeGenerator` v0.2: smooth-union implicit wood surface with indexed shared vertices.
- Deterministic branch hierarchy metadata (parent, stiffness and phase) for future GPU wind deformation.
- 130 individual leaf blades distributed through 13 deterministic crown regions.
- Regression assertions for continuous wood geometry, indexed vertices, generated normals, watertight connectivity, branch hierarchy and leaf geometry.
- Explicit GDScript typing fix for the connectivity traversal test.
- Reduced geometry-generation cost by deriving smooth normals from the indexed mesh instead of repeatedly sampling all branch distance fields.

### Changed
- Replaced the rejected v0.1 overlapping-cylinder and sphere-cluster prototype.
- Kept deterministic tree placement, MultiMesh batching, node names and instance transforms.
- Foliage now uses a two-sided material for single-sided leaf geometry.

### Validation status
- Remote source and test updates are committed to the feature branch.
- Godot parser, automated regression, visual inspection and target-hardware profiling remain pending on the local Godot 4.7.2 runtime.
- Existing SEED_V1 baseline files were not modified.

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

- Procedural tree V4: canonical scalar-grid edge intersection cache added to eliminate floating-point disagreement between shared tetrahedral edges; topology validation pending.

- Procedural tree V5: add extraction diagnostics and remove the 1e-6 interpolation denominator cutoff; local Godot validation pending.

- Procedural tree V6: reduce the face-degeneracy rejection threshold by ten orders of magnitude to test whether discarded small facets caused the 39 open edges; local Godot validation pending.
