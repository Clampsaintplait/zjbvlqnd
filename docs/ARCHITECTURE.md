# Bellfall / place contract

## Restore and verify

Use a blank Baseplate or a copy of this place in **edit** mode, not a running peer. A fresh `rojo build -o Bellfall.rbxl` reconstructs the game from this checkout. For a live Studio window without Rojo sync, run `python3 tools/studio.py` with Rojo on PATH. Send the contents of each printed file, in order, to MCP `execute_luau` with target `edit` and the verified Studio instance ID. Each batch is undoable. Do not press Play between batches. Re-running the same revision is safe.

Run `python3 tools/studio.py --verify` and execute the emitted verification batches the same way. These compare exact editor source and classes and check configured properties. Each should report zero changes. The installer will not replace an unrelated script at a colliding path; review any conflict in Studio rather than forcing it. It does not prune unrelated instances or publish to Roblox. Stop any active Rojo sync before using the installer. Save locally after editing; this bridge exposes play, edit and capture, not Save Place.

## DataModel

`rojo sourcemap --include-non-scripts -o sourcemap.json` gives the exact generated tree. Every runtime script maps by service path under `src/`; `.server.luau` is a Script, `.client.luau` a LocalScript, and plain `.luau` a ModuleScript. Studio-only sync code and test expressions are not installed.

- ReplicatedStorage.Shared: Config, Maid and Net. The server creates Net/{Intent,Feedback,Snapshot} before players spawn. Clients send an action, finite unit direction and short option, never damage or targets. Gateway owns per-player burst and sustained limits. Snapshot returns public handshake information only.
- ServerScriptService.Start boots Services/{Gateway,ProfileService,Roster}. Player attributes hold the current server snapshot. Only server mutations are persisted. Studio uses an isolated memory store and never touches live data.
- ServerStorage.Builders.Rig makes six-joint R6 characters server-side. The default place loads R15 and StarterPlayer has no writable AvatarType; creating R6 explicitly keeps animation independent of avatar settings. Joint anchors are translations, with forward = local -Z and up = +Y.
- StarterPlayer.StarterPlayerScripts.Start boots Controllers.Camera. StarterGui.Bellfall is a persistent safe-inset ScreenGui declared in the project file. Shift or gamepad R3 toggles shoulder lock.
- Workspace contains replicated fighter models, not gameplay scripts. A fallback practice floor is generated only when the original Baseplate is absent.

## Verification

Use `rojo build`, then `luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json src/` with the matching Roblox definitions. In Studio, record a runtime log cursor, start Solo Play, run the corresponding `tests/*.server.luau` and `tests/*.client.luau` expressions in their live VMs, capture the viewport, read all peers' log entries since the cursor, and stop. Use fresh servers between destructive test scenarios. Evidence belongs in `docs/audit/`; never commit private player information or old screenshots as current.
