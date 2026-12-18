# Quality Acceptance Criteria

## The workflow (every significant visual change)
**RESEARCH → SPECIFICATION → CONCEPT → PROTOTYPE → VISUAL INSPECTION → CRITIQUE → REVISION → PERFORMANCE TEST → HUMAN APPROVAL**

| Gate | Evidence required to pass | Who |
|---|---|---|
| Research | Sources labelled [S]/[I]/[M]/[J]; references chosen | Claude (research skill) |
| Specification | Written spec: purpose, budget category, style rules, interactions | Claude |
| Concept | Render/board from ≥ 2 options or 1 option + rationale | Claude → owner glance |
| Prototype | Asset in Blender **and** in Roblox (EditableMesh preview or approved import) | Claude |
| Visual inspection | ≥ 4 angles + gameplay-distance + close-up, **in Roblox lighting** | Claude |
| Critique | Defect list with severity and image refs; must list at least the 3 weakest points even when passing | Claude (visual-review skill) |
| Revision | Each High defect fixed or explicitly deferred with a reason; before/after pair | Claude |
| Performance test | Numbers vs [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md) §4; crowd test for repeated assets | Claude |
| Regression | Lune tests pass; Studio play has no new console errors; existing screenshots re-taken for changed areas | Claude |
| Human approval | Owner sign-off recorded in [HUMAN_APPROVAL_REGISTER](HUMAN_APPROVAL_REGISTER.md) | **Owner** |

## Definition of done (visual asset)
- Scores **≥ 7** on the audit scale in the visual review, or the owner accepts a lower score with a reason.
- No High-severity defect open.
- Within category budget.
- Reads at gameplay distance, and in greyscale for silhouettes.
- Consistent with the approved art direction and the Shard rules.
- Evidence stored under `design/production/evidence/<feature>/`.

## Definition of done (interaction / feel)
- Spec timings met and measured in Studio.
- No reward shown before the server confirms.
- Works at 300 ms latency.
- Reduced-effects path exists.
- FPS unchanged within noise.

## Rules
- "The script ran" is never acceptance.
- A black or missing screenshot is a failed gate, not a pass.
- Two automatic fix attempts per failing item, then human review (CLAUDE.md).
