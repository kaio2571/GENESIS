# M002.1 — River Geometry Correction

## Defect addressed
M002 emitted one horizontal water quad per raster cell using an elevation estimate that was not derived from the final carved terrain. This could place water under the terrain surface, producing fragmented dark artifacts.

## Correction
- Terrain carving and water elevation now share `_river_strength_at_vertex` and `_carved_vertex_height`.
- River segments follow directed D8 edges.
- Each segment is a narrow quad oriented perpendicular to its flow direction.
- Water elevation is the interpolated carved bed plus a small clearance.
- Opaque material avoids transparency sorting artifacts.
- River influence around terrain vertices is symmetric.

## Known limitations
- D8 remains angular.
- Segment junctions may need smoothing/meshing refinement.
- Local pits and flats can still interrupt flow.
- Width is a heuristic based on flow accumulation.
- Flow is static; no animated velocity field.
- Vegetation placement uses base elevation and a river exclusion band, not a full soil moisture model.

## Acceptance criteria
1. No large black checker-like artifacts along channels.
2. Visible connected blue channels over carved beds.
3. Same seed yields same river topology.
4. Different seed changes topology.
5. No regressions in terrain collision or vegetation.
