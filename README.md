# Bellfall

An original R6 arena game for Roblox. Source of truth: `src/` and `default.project.json`. Read [the handoff](HANDOFF.md) before continuing work and [the architecture notes](docs/ARCHITECTURE.md) before syncing.

Install the versions in `rokit.toml` with Rokit or use equivalent standalone binaries, then run:

```sh
rojo build -o Bellfall.rbxl
```

Open the file in Studio and press Play. The build is self-contained; Studio runs with in-memory player profiles. Never enable production DataStore access for a playtest.
