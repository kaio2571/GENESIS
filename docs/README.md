# GENESIS — Documentation Index

This directory contains the project's normative standards, design baseline, architecture notes, research-derived engineering guidance, and development policies.

## Project definition and direction

- [Game Design Definition](GAME_DESIGN_DEFINITION.md) — official concept, player role, gameplay loop, design pillars, vertical slice, and roadmap.
- [Scale and Units Standard v1.0](SCALE_STANDARD_v1.md) — normative physical units, spatial/temporal scales, grid conventions, and migration requirements.
- [GenesisEnvironment v0.1](GENESIS_ENVIRONMENT_V0_1.md) — environmental initialization, temperature field, precipitation forcing, units, provenance, integration contract, and limitations.
- [GenesisTreeGenerator Topology Audit v1](GENESIS_TREE_TOPOLOGY_AUDIT_V1.md) — tetrahedral-complex connectivity diagnostics, synthetic tests, research basis and acceptance gates.
- [GenesisTreeGenerator v0.2](GENESIS_TREE_GENERATOR_V0_2.md) — fused implicit-surface wood geometry, hierarchical branches, leaf blades, NVIDIA GPU Gems alignment, validation requirements, and known limitations.
- [GenesisTreeGenerator v0.1](GENESIS_TREE_GENERATOR_V0_1.md) — historical prototype specification, superseded by v0.2.

## Architecture and implementation

- [M002.1 Architecture Note](ARCHITECTURE_M0021.md) — river geometry correction, known limitations, and acceptance criteria.
- [Architecture, Algorithms and Delivery Optimization](GENESIS_ARCHITECTURE_OPTIMIZATION.md) — research synthesis and proposed architecture, DOD/ECS guidance, adaptive simulation, GDI, PEC-X, metrics, and adoption plan.

## Development policies

- [Autonomous Execution Policy](AUTONOMOUS_EXECUTION_POLICY.md) — continuous execution, autonomy boundaries, safety, validation, and communication.
- [Scripting Guidelines](SCRIPTING_GUIDELINES.md) — safe terminal procedures, observable diagnostics, and execution-status handling.

## Scale registry

- [Scale Register](SCALE_REGISTER.csv) — machine-readable registry of declared scales.

## Document status conventions

- **Normative:** project-wide contract that implementations must follow.
- **Active policy:** operational rule for development and validation.
- **Official conceptual baseline:** approved product direction and gameplay intent.
- **Proposed:** recommendation awaiting explicit adoption or implementation.
- **Architecture note:** records a specific implementation decision, correction, limitation, or acceptance criterion.

A proposal in a research or architecture document does not become an implemented feature or a mandatory project rule merely by being documented. Update the relevant decision record when a proposal is formally adopted.
