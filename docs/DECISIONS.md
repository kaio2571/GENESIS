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

## ADR-002: Pipeline de Execução Contínua

**Status:** Aceita

**Contexto:** O desenvolvimento estava excessivamente fragmentado em comandos e ciclos manuais, mesmo quando as etapas seguintes eram previsíveis e poderiam ser executadas no mesmo fluxo.

**Decisão:** Adotar o Pipeline de Execução Contínua (PEC), com inspeção, implementação, validação, correção limitada, avanço automático e relatório consolidado.

**Regras fundamentais:**
- Um único orquestrador deve conduzir todas as etapas seguras de uma entrega.
- Testes devem produzir relatório consolidado, priorizando falhas e avisos relevantes.
- O pipeline só avança quando os critérios obrigatórios forem aprovados.
- Correções automáticas limitam-se a duas rodadas por entrega.
- Falhas desconhecidas ou arquiteturais interrompem o fluxo.
- Commits, pushes e publicações continuam sujeitos à autorização explícita.

**Consequências:** Menos fragmentação e intervenção manual, com preservação de rastreabilidade, integridade do repositório e rigor de validação.


## ADR-003: Baseline determinístico SEED_V1

**Status:** Aceita — validação automatizada aprovada.

**Contexto:** A introdução do `GenesisSeed` estabeleceu domínios
independentes e determinísticos para terreno, detalhes, umidade e vegetação.
Os resultados não devem ser confundidos com os valores históricos do M002.1,
cuja referência foi produzida antes dessa mudança.

**Decisão:**

- Manter `tests/BASELINE_SEED_V1.json` como referência mensurável da
  configuração registrada.
- Manter `tests/BASELINE_SEED_V1.md` como relatório legível do baseline.
- Calcular fingerprints de troncos e copas a partir das transformações
  determinísticas produzidas pelo gerador.
- Não utilizar `MultiMesh.get_instance_transform()` como fonte de verdade
  em testes headless: o RenderingServer headless não garantiu a leitura
  dos transforms nos testes realizados.
- Disponibilizar arrays de transformações somente quando
  `capture_generation_data` estiver habilitado.
- Preservar a geração gráfica e a sequência de aleatoriedade,
  independentemente da captura.

**Referência validada:**

- Seed principal: `20261128`.
- Seed alternativa: `20261129`.
- Árvores: `1103`.
- Células fluviais: `668`.
- Vértices do terreno: `16641`.
- Triângulos do terreno: `32768`.
- Algoritmo: `SEED_V1`.
- Testes PEC: `120 passed`, `0 failed`, `0 warnings`.

Os fingerprints e tempos medidos estão registrados em
`tests/BASELINE_SEED_V1.json` e `tests/BASELINE_SEED_V1.md`.

**Consequências:**

- A referência histórica M002.1 permanece preservada.
- A referência SEED_V1 passa a ter identidade e metodologia próprias.
- Testes headless não dependem da leitura gráfica do RenderingServer.
- A captura de dados não exige armazenamento de arrays na geração normal.
- Fingerprints representam evidência para a configuração registrada,
  não prova universal de equivalência entre plataformas ou configurações.

## ADR-004: Estado ambiental inicial — GenesisEnvironment v0.1

**Status:** Aceita — implementação e regressão automatizada aprovadas em
28/11/2026.

### Contexto

Os sistemas ecológicos precisam consumir condições ambientais com unidades
explícitas e uma referência espacial consistente. A inicialização ambiental
não deve duplicar a lógica de geração do terreno nem divergir da geometria
fluvial.

### Decisão

Implementar `GenesisEnvironment` como módulo independente responsável pelo
estado ambiental inicial.

A versão 0.1 adota:

- Campo de temperatura em Kelvin calculado por gradiente térmico linear.
- Temperatura de referência padrão de 288.15 K.
- Elevação de referência padrão de 0 m.
- Gradiente térmico padrão de 0.0065 K/m.
- Precipitação uniforme configurável, recebida em mm/h e armazenada em m/s.
- Validação de entradas, resultados físicos e proveniência explícita.
- Saída identificada pelo schema `GENESIS_ENVIRONMENT_V0_1`.

O `WorldGenerator` calcula a superfície final entalhada uma única vez e
compartilha esse array com a malha do terreno, a geometria fluvial e o
`GenesisEnvironment`.

`GenesisTerrain.analyze()` permanece baseado nas elevações hidrológicas
originais nesta versão. Não se altera silenciosamente a referência usada
pela análise de terreno e pela colocação de vegetação.

### Consequências

- O campo térmico acompanha a superfície final, inclusive os canais fluviais.
- O estado ambiental fica disponível no resultado de `WorldGenerator`.
- `main.gd` retém o resultado em `generated_environment`.
- A geração normal não precisa habilitar captura diagnóstica de vegetação.
- Os sistemas seguintes passam a ter um contrato ambiental inicial explícito.

### Limitações aceitas

O gradiente térmico é uma aproximação linear configurável, não um modelo
atmosférico completo. A precipitação é um forçamento uniforme e constante.
Não existem ainda umidade do solo, umidade relativa, vento, radiação,
meteorologia ou evolução temporal neste módulo.

Essas variáveis exigem modelos e validações próprios antes da integração.

### Evidência de validação

- GenesisEnvironment: 23 testes aprovados.
- WorldGeneration: 30 testes aprovados.
- Regressão das oito suítes: 197 aprovados, 0 falhas.
- Inicialização headless do projeto: aprovada.
- `git diff --check`: aprovado.

A validação comprova os contratos e cenários cobertos pelos testes; não
constitui prova universal para toda configuração, escala ou condição física.

A especificação completa está em `docs/GENESIS_ENVIRONMENT_V0_1.md`.

## ADR-005 — Geometria procedural orgânica de árvores v0.2

**Status:** Implementação em branch; validação local Godot 4.7.2 pendente.

### Contexto

A v0.1 foi inspecionada no jogo e rejeitada. Os cilindros eram apenas agregados em uma superfície de renderização, sem fusão geométrica nos encontros entre tronco e galhos. As copas eram agrupamentos de esferas, produzindo silhuetas artificiais e repetitivas.

### Decisão

Substituir a construção lenhosa por uma superfície implícita contínua:
- esqueleto determinístico de 21 segmentos;
- hierarquia pai-filho, rigidez e fase por segmento;
- cápsulas afiladas combinadas por smooth-min;
- amostragem de campo escalar e extração de isosuperfície por tetraedros;
- normais estimadas pelo gradiente do campo;
- indexação da malha para compartilhar vértices coincidentes;
- 130 lâminas foliares distribuídas em 13 regiões de copa.

O modelo mantém os nós MultiMesh `TreeTrunks` e `TreeCanopies`, as transformações de instância e a sequência RNG de posicionamento.

### Alinhamento com NVIDIA GPU Gems

A hierarquia de segmentos, pai-filho, rigidez e fase determinística adota fundamentos conceituais de GPU Gems 3, capítulo 6, *GPU-Generated Procedural Wind Animations for Trees*.

A técnica completa de vento da NVIDIA também requer dados de influência por vértice e deformação no vertex shader. Esses elementos ainda não estão implementados. A extração de superfície implícita é uma decisão de construção geométrica da GENESIS, não uma técnica atribuída à NVIDIA.

Referência: https://developer.nvidia.com/gpugems/gpugems3/part-i-geometry/chapter-6-gpu-generated-procedural-wind-animations-trees

### Consequências

- Tronco e galhos passam a compartilhar uma superfície orgânica fundida, em vez de cilindros sobrepostos.
- A hierarquia estrutural pode alimentar uma futura etapa de animação por GPU.
- A folhagem deixa de usar esferas e passa a usar lâminas poligonais.
- A geração da malha ocorre uma vez por mundo e é compartilhada por MultiMesh.
- O custo real de geração e renderização ainda precisa ser medido no hardware-alvo.

### Critérios de aceitação

- testes de malha indexada, normais e hierarquia aprovados;
- determinismo same-seed e variação alternate-seed aprovados;
- regressão integral e fingerprints SEED_V1 preservados;
- inspeção visual de perto, média distância e longe;
- comparação de FPS, frame time, geração, memória e primitivas;
- ausência de fissuras, junções defeituosas e artefatos de normais.

A especificação está em `docs/GENESIS_TREE_GENERATOR_V0_2.md`. A v0.1 permanece apenas como registro histórico.
