# Game Feel Specification (proposed targets)

The core loop is unchanged: **PULSE → Reveal → Collect → Reward → Upgrade → Discover.**

**Status:** timings below are *proposed targets* from design reasoning. They are **not measured** from competitors (see [GAMEPLAY_RHYTHM_ANALYSIS](GAMEPLAY_RHYTHM_ANALYSIS.md) §4). They are tuned in the vertical slice and checked in Studio.

## 0. Rules for every interaction
1. **Server decides, client decorates.** All rewards, reveals and costs come from the server. The client may *start* cosmetic feedback on input (prediction), but never shows a reward amount the server hasn't sent.
2. **Feedback within 1 frame of input** (≤ 16 ms): button press scale, sound, first VFX frame.
3. **Never block input for an animation.** Sequences can be skipped or overlapped; the next action is accepted immediately.
4. **One motion system:**
   - a shared `Motion` client module with tween presets (`Snap` 0.08 s Quad Out, `Pop` 0.18 s Back Out, `Glide` 0.3 s Quint Out, `Settle` 0.45 s Elastic Out low amplitude)
   - critically damped springs for followers (pets, camera nudges)
5. **Reduced effects** (setting, default off; auto-on at sustained < 40 FPS): particle counts ÷3, no screen shake, no camera FOV kick, shorter popups.
6. **Budgets:** ≤ 300 active particles client-wide; ≤ 4 simultaneous sounds per category; pool and reuse effect instances (no per-event `Instance.new` for hot paths).
7. **Audio** uses the current Audio API (AudioPlayer/AudioEmitter, per best practices). **All sound assets need owner-approved licensing.**

## 1. Interactions

### PULSE activation
- **Trigger:** E / PULSE button / auto pulse.
- **Immediate (0 ms, client):** button squashes to 0.9 then `Pop` back; scanner tip flashes; whoosh sound (pitch ±5% random).
- **Anticipation:** none for manual pulses (speed matters). Auto pulse shows a thin cooldown ring on the button.
- **Primary motion:** ground ring expands from the scanner tip to the pulse radius in **0.35 s** (`Glide`), fading 1→0 alpha.
- **Secondary:** a second fainter ring at +0.08 s; small camera FOV kick +2° → back in 0.2 s (off in reduced mode).
- **UI:** button shows a cooldown sweep (radial) for the real cooldown value from the server stats.
- **Cancellation:** a pulse on cooldown gives a soft "denied" tick + button shake 2 px; no ring.
- **Concurrent:** rings don't stack more than 2; auto and manual share the cooldown (server truth).
- **Performance:** ring = 1 pooled part/beam; no new instances.

### Reveal (server confirms which shards are in range)
- **Immediate (on server reply):** each revealed shard pops from scale 0 → 1.15 → 1 (`Pop`, staggered 30 ms by distance, near first); chime per rarity tier (higher pitch = rarer).
- **Secondary:** brief light flare on the shard's PointLight (brightness ×2 → normal in 0.3 s).
- **UI:** none (the world is the UI). Rare+ also gets a small edge-of-screen arrow if off-screen.
- **Ending:** the last 1.5 s of reveal time the shard blinks (alpha pulse 2 Hz), so expiry is never a surprise.

### Shard attraction and collection
- **Trigger:** server collect (magnet reach / auto pickup).
- **Primary:** shard flies to the player's chest on an arc (0.25–0.4 s by distance, `Quad In`, slight upward arc 1–2 studs), scaling down to 0.4.
- **Secondary:** short trail (Beam/Trail, 0.15 s life) in the shard colour.
- **Impact (on arrival):** 6–10 particle sparks; "+N ◆" number pops at the shard's last position, rising 1.5 studs and fading over 0.6 s; currency counter does a 0.12 s scale punch (1 → 1.12 → 1) and counts up over 0.25 s.
- **Sound:** pickup chime; when many arrive at once, chimes are rate-limited (max 8/s) with rising pitch for streaks (combo feeling).
- **Concurrent:** many shards → numbers merge into one "+N" per 0.2 s window.
- **Reduced:** no trail, 3 sparks.

### Relic discovery (rare)
- **Trigger:** server reveals a relic signal.
- **Anticipation:** the beam rises from the ground over 0.4 s with a low swell sound, so players turn toward it.
- **Approach:** within 20 studs the beam narrows and the relic rotates up out of the ground (0.6 s `Settle`).
- **Collect (hold 0.5 s, existing):** ring fills around the prompt; on complete, a 0.8 s "presentation": relic floats to the camera's side, name card slides in (`Glide`), rarity colour flash on screen edges, 3-note chime.
- **Too hard:** the existing "Needs Strength" popup gets a lock icon and a shake; no reward animation.

### Rare rewards (Epic+ shard, Secret, high-rarity hatch)
- Screen-edge colour glow 0.5 s, rarity banner, unique sound. For Legendary/Secret: 0.25 s slow-mo feel via a camera FOV pulse only (game time is **not** slowed, to keep server authority).

### Pet following
- **Motion:** client-side critically damped spring per pet toward its arc slot (stiffness tuned so lag ≈ 0.25 s), one RenderStepped loop for all pets, update rate halved for pets > 60 studs away, hidden beyond 150 studs.
- **Secondary:** walking bob (sine, amplitude 0.15 studs, frequency from speed); idle breathe (scale Y ±3%, 2 s); look-at the player's move direction.
- **Formation:** arc behind the player, never overlapping the character silhouette from the default camera (fix for audit `08`).

### Pet abilities (Detection pets)
- When a pet detects a relic: pet hops (0.2 s), "!" bubble over it, thin line from the pet toward the signal for 1 s.

### Egg hatching
- **Trigger:** hatch button (server validates and rolls).
- **Anticipation (0–0.9 s):** the egg rises, shakes with increasing frequency, cracks appear (2 decals), and the rarity colour leaks through the cracks. For multi-hatch, all eggs shake in sync.
- **Reveal (0.9–1.4 s):** burst + flash, pet pops out (`Pop`), name and rarity banner; rarer = bigger burst, extra ring and longer hold (up to +0.6 s).
- **Skip:** tap anywhere after 0.3 s jumps to the reveal; auto-hatch uses a 0.6 s compressed sequence.
- **Concurrent:** the server result is already known at trigger, so the sequence is pure presentation; closing it never loses the pet.

### Menu transitions
- Open: window scales 0.95 → 1 and fades in, 0.15 s `Glide`. Close: 0.1 s fade. Tabs cross-fade 0.1 s. Never longer than 0.2 s.
- Buttons: hover lift 2 px (desktop), press 0.92 scale.

### Upgrade purchases (tree)
- Node fills with colour (0.2 s), connecting line lights toward the next node, "+stat" text on the node, purchase sound; the in-world effect is visible on close (e.g. scanner tip brightness steps up for Strength).

### Zone unlocking
- Portal **dissolves its lock** (chains/rings fall away, 0.8 s), the portal disc changes from grey to the zone colour, banner "Enchanted Forest unlocked", fanfare. First travel: 1 s arrival reveal where the camera starts behind the player facing the **landmark** (fix for audit `06`/`10`/`11`).

### Golden / Rainbow transformations
- Pets placed in the machine float in, machine charges (rising hum, 1 s, rings spin up), a flash, and the transformed pet drops out with a gold sheen sweep or a rainbow hue cycle. Failure isn't possible (the existing rules are deterministic); the review step stays as it is.

## 2. Test method
For each interaction, in Studio:
1. Record timings with `os.clock()` stamps in a debug build: input → first visual → server reply → completion.
2. Repeat at 0 / 150 / 300 ms simulated latency (`rbx-network-simulator`).
3. Confirm no reward shown before the server reply.
4. Check FPS with 120 pets visible.
