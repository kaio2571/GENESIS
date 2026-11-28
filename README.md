# GENESIS
### Living Ecosystems — A World Without a Blueprint

**GENESIS is a 3D procedural living-ecosystem simulator that integrates ecological simulation with exploration, investigation, restoration, and experimentation.**

The player takes the role of an **Ecological Guardian**: studying ecosystems, diagnosing environmental changes, and making deliberate interventions while geography, water, climate, organisms, and evolutionary processes continue to interact.

> **The world is not simply generated. It develops — and the player learns to influence it.**

The official concept, gameplay loop, design pillars, vertical-slice target, and ten development phases are defined in [the Game Design Definition](docs/GAME_DESIGN_DEFINITION.md).

Core engineering references:
- [Documentation index](docs/README.md)
- [Physical scale and units standard](docs/SCALE_STANDARD_v1.md)
- [Architecture, algorithms, and delivery optimization research](docs/GENESIS_ARCHITECTURE_OPTIMIZATION.md)
- [Autonomous execution policy](docs/AUTONOMOUS_EXECUTION_POLICY.md)
- [Scripting and terminal execution guidelines](docs/SCRIPTING_GUIDELINES.md)


---

## Vision and scientific foundations

GENESIS explores procedural generation, geomorphology, hydrology, environmental physics, plant functional-structural modeling, individual-based ecology, evolutionary mechanisms, complex systems, and real-time simulation.

The project does not attempt to simulate every natural process at cellular or molecular resolution. Instead, it aims to combine models at appropriate spatial and temporal scales, balancing explanatory value, numerical consistency, visual quality, and computational cost.

### Geomorphology and landscape formation

Terrain is more than a heightmap. Elevation, slope, drainage structure, erosion, sediment movement, and geological constraints determine how a landscape behaves. GENESIS begins with procedural elevation fields and is intended to evolve toward process-informed terrain formation.

### Hydrology

Water movement connects terrain to nearly every ecological process. The research direction includes flow routing, contributing area, watershed delineation, runoff, infiltration, evapotranspiration, and sediment transport.

The initial prototype explores D8 flow routing and accumulation. D8 is a useful first-order grid method, but it routes each cell to one downslope neighbor and has known limitations in representing divergent flow. Alternative methods, including D-Infinity, should be evaluated against defined test landscapes.

Grid accumulation counts must not be confused with physical discharge. Resolution-independent quantities should use physical area, and volumetric flow should only be reported when a corresponding water-balance model supports it.

### Environmental physics

Temperature, solar exposure, humidity, precipitation, wind, soil moisture, and vegetation interact across space and time. The intended model hierarchy distinguishes regional conditions from local microclimates and makes environmental state available to biological systems. Environmental models should use explicit quantities and units, document assumptions, and expose limitations.

### Plant functional-structural modeling

Functional-Structural Plant Models (FSPMs) connect plant architecture with physiological function and environmental conditions. GENESIS will investigate procedural structures such as L-systems and graph grammars alongside functional traits and simplified resource-allocation models. Procedural geometry alone does not establish biological validity; morphology and physiology must be evaluated separately.

### Individual-based ecology

Individual-Based Models represent organisms with their own state, traits, and interactions. Population-level patterns can emerge from individual behavior and environmental feedback. This approach is relevant to competition, predation, reproduction, dispersal, and spatial population dynamics. Its computational costs motivate carefully validated aggregation and simulation LOD methods.

### Evolutionary biology

The evolution research direction includes heritable variation, mutation, selection, genetic drift, reproductive success, and environmental pressures. Fitness is contextual: a trait can be beneficial in one environment and costly in another. Evolutionary mechanisms must operate across generations and population histories. Randomly changing organism attributes is not, by itself, a sufficient model of evolution.

### Complex systems and emergence

Local interactions can generate large-scale patterns that are not explicitly scripted. GENESIS will investigate agent-based models, cellular automata, feedback systems, and self-organization where appropriate. Emergent behavior must remain explainable through the rules, state transitions, and interactions that produce it.

---

## Architecture

GENESIS is organized around eight interconnected systems. They are architectural responsibilities, not a claim that all eight are already implemented.

1. **World Generation Engine** — elevation fields, terrain meshes, multi-scale variation, slope and aspect, terrain classification, watershed-aware structure, erosion research, and deterministic generation from seeds.
2. **Hydrology Engine** — D8 and alternative routing methods, depression treatment, watershed delineation, contributing area, discharge, runoff, infiltration, evapotranspiration, channel geometry, and sediment transport.
3. **Environmental Engine** — solar radiation and energy balance, temperature, humidity, precipitation, evaporation, soil moisture, wind exposure, vegetation effects, and microclimates.
4. **Procedural Life Engine** — species profiles, functional traits, procedural morphology, L-systems, graph-based structures, growth, resource allocation, reproduction, dispersal, and environmental tolerance.
5. **Ecosystem Simulation Engine** — producers, consumers, decomposers, food webs, competition, predation, mutualism, population dynamics, decomposition, nutrient cycling, biomass, and energy accounting.
6. **Evolution Engine** — heritable traits, variation, mutation and recombination where appropriate, natural selection, genetic drift, reproductive success, environmental selection pressures, adaptation, and eventually speciation.
7. **Emergent Behavior Engine** — agent-based behavior, movement, resource-seeking, local interaction rules, feedback, self-organization, and spatial-temporal behavior patterns.
8. **Adaptive Performance Manager** — spatial partitioning, streaming, visual LOD, simulation LOD, MultiMesh instancing, population aggregation, parallel execution, memory budgets, and state persistence across detail transitions.

Near the observer, organisms may receive detailed individual simulation. At greater distances, validated group or population models may be used. Transitions must preserve relevant state and ecological quantities within documented error bounds.

## Design principles

- **Process-driven worlds:** prefer interacting processes over manually authored outcomes wherever feasible.
- **Physical consistency:** represent physical quantities explicitly, with units, assumptions, and validation.
- **Ecological interdependence:** organisms and environmental conditions influence one another through defined mechanisms.
- **Contextual adaptation:** a trait's value depends on the environment and ecological interactions.
- **Emergence:** allow patterns to arise from local rules and feedback rather than hard-coded scenarios.
- **Persistence:** preserve relevant world state and ecological history.
- **Deterministic experiments:** controlled seeds and parameters should make experiments reproducible.
- **Multiscale simulation:** spatial and temporal resolution should match the process being modeled.
- **Measured optimization:** optimize based on profiling and benchmarks, not assumptions.

## Technology

| Area | Current direction |
|---|---|
| 3D engine | Godot 4.7.2 |
| Primary language | GDScript |
| Native extensions | C++ / GDExtension only when profiling justifies them |
| 3D asset creation | Blender |
| Version control | Git |
| Rendering | Vulkan Forward+ and Compatibility evaluation |
| Procedural systems | Explicit mathematical and algorithmic models |
| Data and persistence | Structured, versionable simulation data |

Ecological logic and mathematical models should remain decoupled from rendering and engine-specific scene management.

NVIDIA research such as GET3D, PhysicsNeMo, and Earth-2 is relevant as external reference material for generative geometry, physics-informed computation, and environmental modeling. These projects are not dependencies of GENESIS and are not claimed to be integrated.

The target development hardware includes an AMD Radeon RX 5700 XT. GPU work must therefore consider portable APIs and AMD-compatible execution paths; CUDA-specific solutions cannot be assumed.

## Physical scale standard

GENESIS adopts the following canonical units:

| Quantity | Unit |
|---|---|
| Length | metre (m) |
| Area | square metre (m²) |
| Volume | cubic metre (m³) |
| Time | second (s) |
| Mass | kilogram (kg) |
| Velocity | metre per second (m/s) |
| Acceleration | metre per second squared (m/s²) |
| Force | newton (N) |
| Energy | joule (J) |
| Power | watt (W) |
| Pressure | pascal (Pa) |
| Temperature | kelvin (K) internally; Celsius for display |

**1 Genesis Unit (GU) = 1 metre.**

The world uses X and Z for horizontal coordinates and Y for vertical elevation. Physical scale, simulation resolution, temporal resolution, and visual detail are separate concerns.

The initial terrain prototype represents a 256 × 256 metre area with a 128 × 128 cell configuration. These are prototype parameters, not universal limits.

## Development status

GENESIS is in its foundational prototype stage.

| Area | Status |
|---|---|
| Procedural terrain generation | Initial prototype implemented and executed |
| Seed-based regeneration | Initial prototype implemented |
| Procedural vegetation placement | Initial prototype implemented |
| MultiMesh vegetation rendering | Initial prototype implemented |
| Initial D8 drainage calculation | Experimental prototype |
| River geometry | Under correction and validation |
| Physical scale standard | Defined; integration in progress |
| Environmental simulation | Planned |
| Functional plant growth | Planned |
| Ecosystem dynamics | Planned |
| Evolutionary mechanisms | Planned |
| Persistent ecological worlds | Planned |

A prototype is not considered validated merely because it runs. Hydrology and river geometry remain under evaluation; no claim of a complete hydrological model is made.

## Validation methodology

Each system should have a defined scope, assumptions, measurable outputs, and acceptance criteria before being considered complete.

Validation may include automated unit and integration tests, deterministic reproducibility checks, analytical or reference-model comparisons, physical and ecological consistency checks, resolution-independence experiments, numerical stability tests, performance and memory benchmarks, and regression tests.

Where conservation laws or balances apply, relevant quantities—such as water, biomass, nutrients, and energy—should be accounted for explicitly. Approximation error must be measured and documented rather than hidden.

## Roadmap

1. Geographical foundation and terrain validation.
2. Hydrological modeling and river-terrain interaction.
3. Environmental and climatic simulation.
4. Procedural vegetation and biological development.
5. Ecological interactions and resource dynamics.
6. Organism behavior and population modeling.
7. Hereditary variation and evolutionary mechanisms.
8. Persistent worlds and long-term ecological simulation.
9. Large-scale performance optimization.

Performance architecture will evolve alongside the simulation rather than being postponed until the end.

## Development workflow

GENESIS follows a **Main First, sequential integration** workflow.

- Work is implemented directly on the main branch by default.
- One implementation unit is handled at a time.
- Each unit is analyzed, implemented, tested, reviewed, and consolidated before the next begins.
- Unrelated unfinished changes must not accumulate.
- Existing work must be inspected before modifying files.
- Backups or recoverable commits are required before risky or destructive changes.
- Temporary branches are reserved for exceptional technical cases, not routine feature development.

The objective is to keep main as the single source of truth and in a known, recoverable state.

## Repository structure

The intended repository organization is:

~~~text
GENESIS/
├── project/
├── assets/
│   ├── models/
│   ├── textures/
│   ├── audio/
│   └── animations/
├── src/
│   ├── world/
│   ├── hydrology/
│   ├── ecology/
│   ├── evolution/
│   └── performance/
├── data/
│   ├── biomes/
│   ├── species/
│   └── seeds/
├── benchmarks/
├── tests/
├── docs/
│   └── research/
├── saves/
├── tools/
├── releases/
└── backups/
~~~

The actual repository structure may evolve as implementation requirements become clearer.

## Research references

### Hydrology and terrain
- Tarboton, D. G. (1997). *A new method for the determination of flow directions and upslope areas in grid digital elevation models.* Water Resources Research. https://doi.org/10.1029/96WR03137

### Plant modeling
- Functional-structural plant modeling research. *In Silico Plants* (2026). https://doi.org/10.1093/insilicoplants/diag023

### Individual-based ecology
- Grimm, V. & Railsback, S. F. (2005). *Individual-based Modeling and Ecology.* Princeton University Press. https://press.princeton.edu/books/paperback/9780691125196/individual-based-modeling-and-ecology

### Procedural and generative 3D research
- NVIDIA GET3D. https://research.nvidia.com/labs/toronto-ai/GET3D/
- NVIDIA Neuralangelo. https://research.nvidia.com/labs/dir/neuralangelo/

### Physics-informed and environmental computation
- NVIDIA PhysicsNeMo. https://developer.nvidia.com/physicsnemo
- NVIDIA Earth-2. https://www.nvidia.com/en-us/high-performance-computing/earth-2/

### Engine documentation
- Godot Engine documentation. https://docs.godotengine.org/en/stable/

Additional references, research notes, mathematical models, and experimental results will be maintained in docs/research/.

---

## Project identity

**GENESIS — A World Without a Blueprint.**

An independent experimental project exploring how living worlds can emerge from the interaction of geography, physics, biology, and evolution.

*Active development. Scientific foundations, proposed technologies, and planned systems are distinguished from implemented and validated functionality.*
