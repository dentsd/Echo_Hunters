# Roblox AI Studio: Skills Plan (proposal; nothing installed)

## 1. What already exists (checked 2026-12-14)
| Source | Skills | Use instead of writing our own |
|---|---|---|
| Roblox Studio MCP (official, `get_roblox_skill`) | `rbx-perf-profiling` (MicroProfiler), `rbx-scene-analysis` (rendering/memory/instance counts), `rbx-device-simulator-lua` (mobile UI), `rbx-debug`, `rbx-unit-test`, `rbx-import-asset` (Open Cloud upload), `rbx-generate-animation`, `rbx-network-simulator`, `rbx-docs-search`, `rbx-ugc-validation`, `rbx-instrument-analytics`, `rbx-configs-experimentation`, `rbx-open-cloud-usage`, `rbx-permissions`, `rbx-create-skill` | Performance, mobile, debug, unit tests, docs lookup. **Our skills call these, not duplicate them.** |
| Roblox `get_best_practices` | Current API guidance (Audio API over Sound, Input Action System, Server Authority, SLIM LOD …) | Always read before planning engine work |
| Blender Lab MCP | Tools, not skills; bundled `data/api` + `data/manual` RST docs | Modelling/render/export primitives |
| Claude Code plugins installed | ponytail (+ review/audit), telegram, artifact-*, code-review, security-review | Code review, minimal-diff discipline, notifications |
| Project `.claude/skills/` | **none** | — |

**Gap:** nothing covers art direction, Blender asset production to our standards, world composition, UI/UX standards, game-feel tuning or competitor research. Those are the skills to write.

## 2. Convention
Claude Code skills live in `<scope>/.claude/skills/<skill-name>/SKILL.md` with YAML frontmatter:
- `name`
- `description`: the activation trigger. It is what Claude matches on, so it must be specific.

Supporting files (checklists, scripts) go in the same folder.

Scopes:
- **Studio level** (`~/.claude/skills/`): universal Roblox/Blender craft, used by every future game.
- **Project level** (`C:\Rdev\Echo_Hunters\.claude\skills\`): a thin layer naming Echo Hunters' style sheet, budgets and paths, linking to the studio skill.

**Note:** `.claude/**` is edit-denied in this project's settings. Installing project skills needs the owner to lift that rule or copy the files in.

## 3. Consolidation
The brief lists 8 roles. Two pairs overlap enough to merge:
- **C1 Art Director + C8 Visual QA → `roblox-visual-review`.** Critique and acceptance are the same act at different gates, and one checklist keeps them consistent.
- **C3 Environment + C4 UI/UX** stay separate: different tools, different evidence.

Result: **7 skills** (6 studio-level + 1 project overlay pattern).

## 4. Proposed skills

### S1 `roblox-visual-review` (studio; covers C1 + C8)
- **Purpose:** art direction checks, critique and visual acceptance of any asset, scene or screen against a style sheet.
- **Activation:** "review/critique this asset/screen", before any visual commit, after a render or screenshot, at the HUMAN APPROVAL step.
- **Inputs:** the style sheet (project), the asset's category budget, screenshots/renders from ≥4 angles plus a gameplay-distance shot, the before image.
- **Tools:**
  - Blender MCP: render, area screenshot
  - Studio MCP: `screen_capture` (window must be visible)
  - Read, for images
- **Workflow:**
  1. Collect the evidence set; reject the review if any required view is missing.
  2. Check silhouette (squint/greyscale), read distance, colour hierarchy, materials vs standard, consistency with references (Shards).
  3. List defects by severity, each with an image reference.
  4. Score 0–10 on the studio scale.
  5. Compare before/after.
  6. Write the verdict to the approval register; owner sign-off required for "accept".
- **Standards:** [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md), [QUALITY_ACCEPTANCE_CRITERIA](QUALITY_ACCEPTANCE_CRITERIA.md).
- **Deliverables:** review note with images, score, defect list, regression check.
- **Acceptance:** every defect has evidence; no "looks good" without a gameplay-distance view.
- **Failure modes:**
  - judging from Blender only (Roblox lighting changes colour)
  - black Studio captures
  - confirming instead of hunting for problems
- **Safety:** read-only; never edits assets while reviewing.
- **Example:** "Review the optimised fox" → finds leg faceting and lost eye gloss (it happened in this pass).

### S2 `blender-roblox-asset` (studio; C2)
- **Purpose:** produce a Roblox-ready asset in Blender to standard, then preview it in Roblox.
- **Activation:** "model/make/optimise a pet/prop/scanner in Blender", "export for Roblox".
- **Inputs:** approved concept/spec, category budget, style sheet.
- **Tools:** Blender MCP; the scripts in `design/production/pipeline/`; Studio MCP for the EditableMesh preview; `rbx-import-asset` only after approval.
- **Workflow:** follows [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md) §2 steps 1–8 exactly, then hands off to S1.
- **Standards:**
  - new scene per asset
  - Standard view transform
  - sRGB palette atlas
  - pivots at joints
  - `use_active_scene`
  - re-parse exports
- **Deliverables:** .blend, FBX + GLB, palette PNG, renders, Roblox preview screenshots, stats table.
- **Acceptance:** S1 passes; counts within budget; preview faces −Z and stands at y = 0.
- **Failure modes:**
  - decimating small parts
  - linear colour in an sRGB PNG
  - glTF leaking other scenes
  - forgetting the 180° turn
- **Safety:** never upload or import with Upload on without approval; never touch the owner's existing scenes.
- **Example:** this pass's crystal fox.

### S3 `roblox-environment-design` (studio; C3)
- **Purpose:** compose readable, performant zones and hubs.
- **Activation:** "build/rework a zone/hub/landmark", "lighting pass".
- **Inputs:** zone brief, palette, gameplay paths (node spots, portals, stations), budgets.
- **Tools:**
  - Studio MCP (execute_luau, screen_capture)
  - `rbx-scene-analysis`
  - `rbx-perf-profiling`
  - Blender for hero props
- **Workflow:**
  1. Blockout of paths and sightlines.
  2. Landmark visible from the arrival point (portal **beside** the view, never in front).
  3. Lighting preset per zone, readable floor first, mood second.
  4. Props in instanced sets.
  5. Streaming setup.
  6. Screenshots from arrival, mid, landmark and top.
  7. Hand to S1 and S6.
- **Standards:**
  - each zone hidden from the others (no floating zones in the sky)
  - ≤ N dynamic lights per zone (see standards)
  - landmark silhouette readable at 100 studs
- **Deliverables:** before/after screenshots, light/part counts, perf numbers.
- **Acceptance:** arrival shot shows the landmark; desktop p95 ≤ 18 ms; mobile check done.
- **Failure modes:** mood lighting too dark; portals as focal points; everything loaded at once.
- **Safety:** isolated test place; production world changes only via `src/` commits.

### S4 `roblox-ui-ux` (studio; C4)
- **Purpose:** HUD and menu hierarchy, responsive layout, icon/typography system, UI motion.
- **Activation:** "design/fix a screen/menu/HUD", "mobile UI".
- **Inputs:** screen purpose, style sheet, input types (PreferredInput).
- **Tools:**
  - Studio MCP UI screenshots
  - `rbx-device-simulator-lua`
  - `get_best_practices` (UserInputService.PreferredInput, Input Action System)
- **Workflow:**
  1. One primary action per screen.
  2. Layout with UIScale/constraints.
  3. Test 3 devices (phone portrait/landscape, tablet, desktop).
  4. Motion via a shared tween module.
  5. Screenshots per device.
- **Standards:**
  - touch targets ≥ 44 pt
  - numbers abbreviated (1.2M)
  - never colour-only rarity
  - one window at a time
- **Deliverables:** per-device screenshots, interaction notes.
- **Acceptance:** no clipped text or overlap on 3 devices; primary action reachable by thumb.
- **Failure modes:** forcing GUIs enabled for screenshots (it corrupted state in this pass); desktop-only testing.
- **Safety:** cosmetic only; no change to server rules.

### S5 `roblox-game-feel` (studio; C5)
- **Purpose:** tune responsiveness and juice per [GAME_FEEL_SPECIFICATION](GAME_FEEL_SPECIFICATION.md).
- **Activation:** "make X feel better/juicier/snappier", VFX/audio coordination.
- **Inputs:** interaction spec, footage measurements (when available).
- **Tools:**
  - Studio MCP play + console
  - `rbx-network-simulator` (feel under latency)
  - `rbx-perf-profiling`
  - Audio API (best practice)
- **Workflow:**
  1. Client-predicted cosmetic response on input.
  2. Server confirmation drives the reward; cosmetics never grant.
  3. Implement with a shared spring/tween module.
  4. Test at 0/150/300 ms latency.
  5. Add a reduced-effects path.
- **Standards:** feedback ≤ 1 frame after input; no gameplay waits for an animation; a reduced-effects toggle.
- **Deliverables:** timing table measured in Studio, latency test notes.
- **Acceptance:** spec timings met; no desync; FPS unchanged.
- **Failure modes:** cosmetic code deciding rewards; effects that hide gameplay (Sparkles).
- **Safety:** server authority untouched; reviewed by security-review for remote changes.

### S6 `roblox-performance` (studio; C6)
- **Purpose:** frame-time, memory and draw-call budgets; stress tests; mobile.
- **Activation:** "is it fast enough", before any slice sign-off, after adding many instances.
- **Tools:**
  - `rbx-perf-profiling`
  - `rbx-scene-analysis`
  - `rbx-device-simulator-lua`
  - Studio MCP for RenderStepped sampling (method used in this pass)
- **Workflow:**
  1. Baseline.
  2. Change.
  3. Stress: 12 players × 10 pets equivalent.
  4. MicroProfiler capture on a device profile.
  5. Compare to budget.
- **Standards:** see [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md) §4.
- **Deliverables:** numbers table (avg/p95/max, instance/light counts, memory).
- **Acceptance:** within budget on the mobile profile.
- **Failure modes:** trusting vsync-capped desktop numbers (seen this pass).
- **Safety:** test place only.

### S7 `game-design-research` (studio; C7)
- **Purpose:** source-verified competitor and design research.
- **Activation:** "research how X does Y", "compare with competitors".
- **Tools:** WebSearch, web-fetch, video (when available), Read.
- **Workflow:**
  1. Define questions.
  2. Find primary sources (official pages, dev blogs) before guides.
  3. Label every claim [S]/[I]/[M]/[J].
  4. Record the date.
  5. List the footage needed.
- **Standards:** CLAUDE.md research integrity (no invented metrics; CCU ≠ retention).
- **Deliverables:** research doc + source table.
- **Acceptance:** no unlabelled claim.
- **Failure modes:** script/cheat sites; confusing games with similar names (seen: Tap/Tapping Simulator).
- **Safety:** no downloading competitor assets; no scraping behind logins.

### Project overlay: `echo-hunters-style` (project)
- A few lines linking to [ECHO_HUNTERS_ART_DIRECTION](ECHO_HUNTERS_ART_DIRECTION.md) (once approved), the budgets, the evidence folder, and "Shards are the reference — never modify them".
- Loaded together with S1–S5.

## 5. Install plan (after approval)
1. The owner approves the list and the studio/project split.
2. Write S1, S2 and S6 first (needed for the vertical slice) as `~/.claude/skills/<name>/SKILL.md`, each with its checklist file.
3. Test each on one real task; revise once.
4. Then S3–S5, S7, and the project overlay (needs the `.claude/**` edit rule handled by the owner).

No external dependencies are needed.
