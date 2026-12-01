# Jern Client

A Minecraft launcher for Windows, built with **Tauri 2 (Rust)** and **React** - no Electron, no bundled browser.
Installers: `.exe` (NSIS) and `.msi`.

Jern Client is a fork of [Millida Launcher](https://github.com/millida/launcher) (GPL-3.0). See [FORK.md](FORK.md)
for exactly what was changed and what does not work yet.

## What it does
- Installs any Minecraft version; Fabric, Quilt, Forge and NeoForge; downloads the right Java for each version.
- Modrinth and CurseForge: mods, resource packs, shaders and modpacks.
- **Modpacks: pick the version to install** (Minecraft version and release-channel filters, like on Modrinth).
- FPS Boost, profiles/instances, worlds, screenshots, skins, offline accounts and Microsoft accounts.
- **Discord Rich Presence with an on/off switch** in Settings (needs your own Discord Application ID).
- Game folder can be moved; updating the launcher never touches game data (it lives in your user profile).
- No telemetry.

## Build it
Needs [Bun](https://bun.sh), [Rust](https://rustup.rs) and the Windows C++ build tools. See [BUILDING.md](BUILDING.md).

```
bun install
bun run tauri build        # installers in src-tauri/target/release/bundle/{nsis,msi}
```

Build-time settings (all optional; set them as environment variables):

| Variable | Purpose |
|---|---|
| `JERN_MS_CLIENT_ID` | Your Microsoft (Azure) application id. **Required for Microsoft sign-in**; without it only offline accounts work. |
| `JERN_DISCORD_APP_ID` | Default Discord Application ID. Players can also paste one in Settings. |
| `JERN_BACKEND` | URL of your own backend for the account/social features. Unset = those features are off and nothing is sent. |

## Build it on GitHub (recommended)
Push this repository to GitHub, then **Actions -> Build installers -> Run workflow**, or push a tag such as `v1.0.0`
(the tag must match the version in `src-tauri/tauri.conf.json`). The `.exe` and `.msi` are attached to a Release.
Set `JERN_MS_CLIENT_ID` (and optionally `JERN_DISCORD_APP_ID`) under *Settings -> Secrets and variables -> Actions ->
Variables*.

## License
GPL-3.0-only (see [LICENSE](LICENSE), [NOTICE](NOTICE), [THIRD-PARTY.md](THIRD-PARTY.md)).
Anyone who receives a build of Jern Client has the right to its full source code.
