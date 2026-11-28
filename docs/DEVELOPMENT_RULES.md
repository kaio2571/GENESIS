# GENESIS — Development Rules

## 1. Development sequence

Work directly on `main` by default.

Use this sequence:

1. Analyze the current implementation.
2. Define scope and acceptance criteria.
3. Inspect affected files and existing changes.
4. Implement one coherent change.
5. Run targeted tests.
6. Run relevant regression tests.
7. Review the complete diff.
8. Update documentation.
9. Commit the validated result.
10. Proceed to the next task.

Use temporary branches only when technically justified.

## 2. Protect existing work

- Inspect Git status before modifying files.
- Never overwrite unreviewed changes.
- Create recoverable backups before risky or destructive operations.
- Do not commit unrelated files.
- Do not claim local tests were executed unless their output confirms it.
- Do not treat editor startup or script scanning as a substitute for tests.

## 3. Validation

Every implementation must have explicit acceptance criteria.

Use the smallest relevant test suite first, followed by regression tests.

For procedural generation, preserve reference configurations and compare:
- Output counts.
- Geometry.
- Deterministic placement.
- Relevant fingerprints or stronger canonical comparisons.

A matching fingerprint is evidence, not a universal proof of equivalence.

## 4. Scope control

- Implement one task at a time.
- Do not reopen validated work without a reproducible defect,
  failed validation, or essential unmet requirement.
- Limit correction cycles to two before reassessing the technical approach.
- Keep nonessential ideas in the backlog.
- Do not begin the next phase before the current deliverable is validated
  and documented.

## 5. Technical integrity

- Preserve existing behavior unless a change is explicitly required.
- Distinguish implemented capabilities from planned capabilities.
- Validate assumptions before expanding supported configurations.
- Document known limitations and compatibility constraints.
- Prefer explicit interfaces and reproducible tests over duplicated logic.

## 6. Documentation

Update the relevant records when architecture or behavior changes:

- `docs/DECISIONS.md`: accepted architectural decisions and rationale.
- `CHANGELOG.md`: user-visible and technical changes.
- `docs/DEVELOPMENT_RULES.md`: development and validation process.

## 7. Phase transitions

At each phase transition:
- Consolidate implementation status.
- Record completed tests and evidence.
- Record limitations and deferred work.
- Define the next phase's scope and acceptance criteria.

A phase is not complete merely because code exists; its acceptance criteria
must be validated and its work consolidated.
