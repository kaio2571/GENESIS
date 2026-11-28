# GENESIS — Physical Scale & Units Standard v1.0

**Status:** Normative project standard  
**Applies to:** terrain, hydrology, climate, vegetation, animals, animation, physics, ecology, evolution, persistence, tools and imported assets.

## 1. Canonical spatial unit

**1 GU (Genesis Unit) = 1 metre (m).**

Godot world coordinates are expressed in metres. A value of `Vector3(1, 0, 0)` represents one metre along the X axis. Do not scale the world root to compensate for incorrectly authored assets.

- Horizontal plane: X/Z.
- Vertical axis: Y.
- Positive Y: upward.
- Distances: metres (m).
- Areas: square metres (m²).
- Volumes: cubic metres (m³).

## 2. Canonical physical units

| Quantity | Canonical unit | Notes |
|---|---|---|
| Length / position | m | Godot world coordinates |
| Area | m² | Never store as an unlabelled scalar |
| Volume | m³ | Water, biomass volume where applicable |
| Time | s | Simulation timestamps and durations |
| Mass | kg | Organism and material mass |
| Velocity | m/s | Movement and water flow |
| Acceleration | m/s² | Includes gravity |
| Force | N | kg·m/s² |
| Energy / work | J | kg·m²/s² |
| Power | W | J/s |
| Pressure | Pa | N/m² |
| Density | kg/m³ | Material and water density |
| Temperature | K internally | Display may use °C |
| Rainfall rate | m/s internally | Convert input mm/h at ingestion |
| Volumetric flow | m³/s | River discharge |
| Soil moisture | m³/m³ | Volumetric water content, dimensionless |
| Angle | rad | Convert degrees at UI boundaries |

Do not mix Celsius and Kelvin in physical equations. Use Kelvin internally for thermodynamic calculations; Celsius is a display/input convention.

## 3. Initial world profile (M001/M002)

| Parameter | Standard |
|---|---:|
| World extent | 256 m × 256 m |
| World area | 65,536 m² = 0.065536 km² = 6.5536 ha |
| Terrain cells | 128 × 128 |
| Cell spacing | 2 m |
| Terrain vertices | 129 × 129 |
| Physics tick target | 60 Hz |
| Physics timestep | 1/60 s |
| Initial ecology base tick | 1 s |

The 2 m terrain cell spacing is the current prototype's base grid, not a universal limit. Future systems may use finer or coarser grids, but must declare their physical spacing and sampling method.

## 4. Time domains

- Physics and collision: fixed-step target of 1/60 s.
- Rendering: variable frame rate; never use render delta as the authoritative ecological clock.
- Ecology: initial base update of 1 s, with system-specific slower schedules allowed.
- Climate and geology: may run at coarser simulated intervals, but all timestamps remain expressed in seconds.
- Long-term evolution: use accumulated simulation time, not frame count.

Every subsystem must document its own timestep and how it exchanges state with other time domains.

## 5. Asset authoring and import

- Blender scene units: Metric, Unit Scale 1.0.
- One Blender unit represents one metre.
- Apply object transforms before export.
- Model dimensions must be authored in metres.
- Godot import scale should normally remain 1.0.
- Do not compensate for wrong source dimensions by scaling the whole environment.
- Record dimensions for biological assets: total height/length, body width, mass range and relevant animation root scale.

## 6. Simulation resolution versus physical scale

These are separate:

- Physical scale determines what one metre, kilogram or second means.
- Spatial resolution determines the distance between samples/cells.
- Temporal resolution determines the simulated interval per update.
- Visual LOD determines mesh/shader/animation detail.

LOD may simplify representation, but must preserve physical dimensions and relevant conserved quantities. Transitions between individual, group and population representations must account for population, biomass, energy and state.

## 7. Large-world coordinates

Do not enlarge floating-point world coordinates indefinitely.

Future large-world support must use:
- integer chunk/tile coordinates for global addressing;
- local floating-point coordinates relative to the active origin;
- origin rebasing when required;
- persistent positions stored in canonical metres or integer grid coordinates with declared spacing.

A chunk coordinate must never be mistaken for metres. Conversion must be explicit.

## 8. Hydrology and terrain grid

Each hydrology/terrain grid must declare:
- cell spacing in metres;
- grid origin and orientation;
- whether values represent cell centers, corners or vertices;
- elevation datum in metres;
- flow accumulation units (cell count, contributing area m², or discharge m³/s).

Important correction for future hydrology work: raw D8 accumulation counts cells. It is not discharge. To compare grids of different resolution, prefer contributing area in m² and later a rainfall/runoff model for m³/s.

## 9. Data and API naming

Use unit suffixes in names where ambiguity is possible:
- `world_size_m`
- `cell_size_m`
- `height_m`
- `distance_m`
- `velocity_m_s`
- `mass_kg`
- `temperature_k`
- `rainfall_m_s`
- `flow_m3_s`
- `time_s`

Avoid ambiguous names such as `scale`, `speed`, `size`, `height` or `temperature` in shared simulation APIs unless their unit is defined in the type/schema documentation.

## 10. Acceptance requirements

A subsystem is not scale-compliant until:
1. all physical quantities have declared units;
2. all conversions occur at explicit boundaries;
3. imported assets are checked against metre dimensions;
4. no hidden root scaling is used;
5. spatial and temporal resolutions are declared;
6. tests cover representative conversions and dimensions;
7. LOD does not alter physical size or conserved state.

## 11. Migration policy

M001/M002 are prototypes and contain some legacy unitless variable names and embedded numeric constants. Do not silently reinterpret their values. During each subsystem revision:
1. identify each quantity and its intended unit;
2. rename variables with unit suffixes;
3. centralize shared constants;
4. add conversion functions and tests;
5. compare output against the previous seed and record expected changes.

The standard is normative from v1.0 onward. Legacy code is migrated incrementally, not by a risky global search-and-replace.
