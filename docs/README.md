# GENESIS Scale Standard v1.0

Normative physical-unit standard for the entire game.

Canonical project root:
`/mnt/AILocal/Downloads/GENESIS`

Canonical Godot project:
`/mnt/AILocal/Downloads/GENESIS/project`

Canonical spatial unit:
**1 GU = 1 metre.**

See `docs/SCALE_STANDARD_v1.md` for the complete contract.

The included `genesis_units.gd` is the first shared unit conversion module. It is additive and does not silently change legacy generator values. The migration must happen subsystem by subsystem with tests.
