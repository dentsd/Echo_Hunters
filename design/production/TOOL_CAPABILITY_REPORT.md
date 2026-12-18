# Tool Capability Report

Status as of 2026-12-14. **Verified** = I ran it in this project and saw the result. **Documented** = read in official docs, not run. **Blocked** = tried and refused, with the reason.

## Tools in use

| Tool | State | Verified evidence | Limits found |
|---|---|---|---|
| Roblox Studio MCP | Connected | Luau execution in Edit/Server/Client, play start/stop, game-tree search, console, UI screenshots (v1.0–v1.3 builds) | 3D viewport captures are sometimes black (UI captures are reliable). One place per Studio window. `save_place`, `insert_asset`, `generate_*`, `http_get`, `upload_image` are deny-listed in project settings on purpose. |
| Blender Lab MCP (`blender`, local scope) | Connected | Scene inspection, Python (`bpy`), bmesh modelling, materials, lights, camera, area screenshots, EEVEE renders, FBX/GLB export, triangle counts — see [CRYSTAL_FOX_QUALITY_REVIEW](CRYSTAL_FOX_QUALITY_REVIEW.md) | `render_viewport_to_path` ignores the given path and writes to `%TEMP%\blender_*\blender_mcp\`; use `bpy.ops.render.render(write_still=True)` with `scene.render.filepath` instead. glTF export includes **every scene** unless `use_active_scene=True`. |
| Web search | Works | Competitor and Roblox-doc research in this pass | US results; many hits are code/script spam sites — filtered out. |
| Web fetch (via fetch agent) | Partly works | create.roblox.com, roblox.com game pages, biggames.io, allthings.how | blender.org and projects.blender.org are refused by the fetch proxy. Some roblox.com game pages return "Error occurred" or 404. |
| Video inspection | **Not available** | — | No tool here can play YouTube/Twitch footage or step through frames. All timing claims about competitors are therefore unmeasured (see research docs). |
| Graphify | Connected (MCP) | Not needed this pass: the codebase is small enough that targeted Grep/Read was cheaper | Luau support not benchmarked yet. |
| Ponytail | Active (skill/hook) | Applied: smallest-change rule, no new dependencies | — |
| Telegram | Outbound only | Summaries + images to the owner's chat | Inbound messages don't reach the session; never an approval channel. |
| Lune / Selene / StyLua | Installed | 82 Lune tests passing at `acbd3b5` | — |
| `uv`, `curl`, `pip`, `winget` in Bash | **Blocked by project deny rules** | — | Intentional; Claude Code can still launch uv as an MCP server. |

## What this means for production

- **Blender → files:** fully verified.
- **Files → Roblox:** not verified yet. The Importer is a Studio UI flow, so MCP can't drive it, and its "Upload to Roblox" switch is on by default. See [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md) §4 for the approval-gated step.
- **Visual review** works in Blender (renders) and for Roblox UI. Roblox 3D screenshots are unreliable, so in-game 3D checks may need the owner's eyes or a video capture.
- **Competitor research** is limited to written and official sources until video analysis is possible. Footage needed is listed in [COMPETITOR_DEEP_RESEARCH](COMPETITOR_DEEP_RESEARCH.md) §7.
