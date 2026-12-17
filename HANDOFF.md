# Bellfall — immediate account handoff

**STOPPED by request during Phase 2.** Resume from the tip of GitHub `main` (commit subject: `Checkpoint: account handoff before quota limit`). Previous checkpoints: `fcae2fd` foundation, `cbd39b1` academy. The user approved original anime designs. Do not mistake staged art for playable kits.

## Next exact task — finish Phase 2 QA first

1. Read the relevant repo skills and [architecture/restore notes](docs/ARCHITECTURE.md). Reconnect to the intended Studio place **85616827989299**; discover its current instance ID, do not reuse another session's peer IDs. Last action was **Stop**, confirmed by Studio. No publish or Save Place was performed. Do not assume unsaved edits survived closing the window.
2. With Rojo on PATH, run `python3 tools/studio.py --verify` and send the emitted Luau batches in order to MCP `execute_luau` in edit mode. If restoring a blank place, run `python3 tools/studio.py` first and apply its batches, then verify. Alternatively `rojo build -o Bellfall.rbxl` and open that build. Do not sync `staged/`. All exact source hashes are in [PROGRESS.json](PROGRESS.json).
3. With Studio visible and the 3D viewport active, start a fresh solo session. Run **`tests/combat.server.luau` on the server** and **`tests/motion.client.luau` on the client**. Neither has run yet. Check every peer's Output, movement, real controls, training AI and hitstop. Inspect the roster/chat overlap and fix any failures. Recheck native R6, approach, courtyard, bridge, fracture and regeneration views. Stop play; checkpoint the results. Only then begin Phase 3 Mira.

## Exact state at stop

- Studio matched **all 28 scripts under src/** by editor SHA-256 just before the last solo launch. No later script edits. StarterGui.Bellfall, StarterPlayer settings, streaming and Realistic lighting are in `default.project.json`, not separate scripts. Workspace.Starfall was generated in Edit. The original template is preserved in ServerStorage.OriginalTemplate. Player rigs, Practice actors, Net and transient effects are created at runtime.
- Phase 0: custom server-created R6, camera/lock, validated network, mock and session-locking profile service. Solo spawn, movement, respawn, lock and mock save passed; both clients saw both R6 rigs in a two-player smoke test. Live persistence is untested.
- Phase 1: 4,806 anchored parts; 525 fracture groups. Real solo test broke 116 pieces in 27 groups with 22 chips, then restored all measured properties; a second cycle moved a player clear and matched all 4,794 visible transforms/colors. Zero game errors or warnings in the clean run. Replay files: `tests/arena.server.luau`, then `tests/restored.server.luau` after 22 s. Native art audit remains open.
- Phase 2: installed server overlap/guard/dash/combo/launch/ragdoll/awakening logic, three practice rigs, procedural six-joint clips, client impact feedback, input and an initial responsive HUD. Local Rojo build, compilation and strict type analysis passed. Last solo startup reached server/client, initial log cursor returned zero messages. **Not a combat QA pass.** Only Mira is selectable, using generic training moves, not her signature kit.
- Phases 3–7: implement Mira, Rook, Kite, Vesper/Atlas and Flint in order. Domain gameplay/clashes, rhythm, adaptation and relic logic are not wired. Phases 8–9: finish responsive UI/profile integration, wins, audio, late-join, two-client and device audits. No production sign-off.

## Live script mirror

- `src/ReplicatedStorage/Shared/Codex.luau`
- `src/ReplicatedStorage/Shared/Config.luau`
- `src/ReplicatedStorage/Shared/Maid.luau`
- `src/ReplicatedStorage/Shared/Net.luau`
- `src/ServerScriptService/Services/Battle.luau`
- `src/ServerScriptService/Services/Combat.luau`
- `src/ServerScriptService/Services/DestructionService.luau`
- `src/ServerScriptService/Services/Gateway.luau`
- `src/ServerScriptService/Services/ProfileService.luau`
- `src/ServerScriptService/Services/Ragdoll.luau`
- `src/ServerScriptService/Services/Roster.luau`
- `src/ServerScriptService/Services/State.luau`
- `src/ServerScriptService/Services/Training.luau`
- `src/ServerScriptService/Start.server.luau`
- `src/ServerStorage/Builders/Approach.luau`
- `src/ServerStorage/Builders/Arena.luau`
- `src/ServerStorage/Builders/Campus.luau`
- `src/ServerStorage/Builders/Kit.luau`
- `src/ServerStorage/Builders/Landscape.luau`
- `src/ServerStorage/Builders/Rig.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/AnimController.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/AudioController.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Camera.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Hud.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Input.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/VFXController.luau`
- `src/StarterPlayer/StarterPlayerScripts/Controllers/WorldEffects.luau`
- `src/StarterPlayer/StarterPlayerScripts/Start.client.luau`

## Preserved, **not installed** (outside Rojo)

- `staged/ServerStorage/Builders/Costume.luau` — five original R6 costumes, awakened variants, three relics, porcelain general and eight-spoke dial. `Costume.apply(model, style, ascended, relicIndex, asAtlas)`; does not scale the model or implement adaptation.
- `staged/StarterPlayer/StarterPlayerScripts/Controllers/Familiars.luau` — Hound, Heron, Swarm, Toad and Mammoth. Call create/pose, then destroy.
- `staged/StarterPlayer/StarterPlayerScripts/Controllers/Sanctums.luau` — celestial enclosure, great-bell Crimson Shrine, sunset station, ink garden. Call create/step, then destroy.
- `staged/StarterPlayer/StarterPlayerScripts/Controllers/SpellFX.luau` — 15 procedural effect sequences via cast. Not connected to the live VFX controller.
- `staged/drafts/Hud.luau` — interrupted worker's later draft. Compare against the synced HUD; do not blindly replace. The other worker outputs (Campus, Landscape, Ragdoll and AnimController) already matched src byte for byte. ProfileService was created directly in src.

## Evidence and limitations

Studio sometimes returned only UI over a dark 3D layer even for the untouched Baseplate. The initial Phase 2 HUD showed the platform chat notice over the roster. Diagnostic PNGs are real captures, **not** visual approval. Watermarked geometry previews are supplementary offline renders from Studio part data, not in-engine screenshots. Preserved renderer and data: `tools/geometry/render.py`, `tools/geometry/trace.cpp`, `tools/geometry/retreat.json`, `tools/geometry/fixture.json`. Renderer needs Pillow, Inter and g++/OpenMP.

- [docs/audit/phase0_render_diagnostic.png](docs/audit/phase0_render_diagnostic.png)
- [docs/audit/phase1_geometry_grove.png](docs/audit/phase1_geometry_grove.png)
- [docs/audit/phase1_geometry_hall.png](docs/audit/phase1_geometry_hall.png)
- [docs/audit/phase1_geometry_overview.png](docs/audit/phase1_geometry_overview.png)
- [docs/audit/phase1_geometry_torii.png](docs/audit/phase1_geometry_torii.png)
- [docs/audit/phase1_viewport_diagnostic.png](docs/audit/phase1_viewport_diagnostic.png)
- [docs/audit/phase2_hud_diagnostic.png](docs/audit/phase2_hud_diagnostic.png)
