# Bellfall — Studio handoff

**Status: IN PROGRESS** · Original R6 battlegrounds · Starfall Retreat.

**Next:** Recheck the rendered R6 avatar, then install the academy and exercise a full fracture/restore cycle.

## Studio and Git

Use the latest `main` checkpoint (`git log -1 --oneline`), not an older branch. Studio place 85616827989299 began as a blank Baseplate. The edit tree was synced and script digests were checked; play is stopped. The bridge has no Save Place action. This is not a publish. If the window has been closed or changed, restore from this checkout with [the installer](docs/ARCHITECTURE.md) and verify before playing.

## Checkpoints

- **0 · Foundation & R6** (in progress): Custom six-joint rigs, respawn, shoulder camera, validated network and session-locked persistence. Solo: six motors, mock save, invalid inputs, camera/Shift, movement and respawn passed. Fresh run: 0 script errors, 0 warnings. Two-client session: both observed both R6 models at matching positions, no server or client errors. Ten scripts matched by SHA-256. [`phase0_render_diagnostic.png`](docs/audit/phase0_render_diagnostic.png) **Pending:** Native 3D viewport audit: only the UI and lock dot were visible in this capture.

## Open verification

- Studio’s captures sometimes return UI with a dark 3D layer, including on the untouched Baseplate. Diagnostic frames are not art approval. Recheck in a visible Studio window.
- Live DataStore calls are intentionally disabled in Studio.
