# Building Jern Client

## Requirements (Windows)
- [Bun](https://bun.sh) 1.x
- [Rust](https://rustup.rs) - the exact toolchain is pinned in `rust-toolchain.toml`; rustup installs it by itself
- Visual Studio Build Tools with the "Desktop development with C++" workload
- WebView2 (preinstalled on Windows 10/11)

## Build the installers
```
bun install
bun run tauri build
```
Results: `src-tauri/target/release/bundle/nsis/*.exe` and `src-tauri/target/release/bundle/msi/*.msi`.

## Settings baked in at build time (environment variables, all optional)
| Variable | Meaning |
|---|---|
| `JERN_MS_CLIENT_ID` | Your Azure application id. Without it Microsoft sign-in is unavailable (offline accounts still work). |
| `JERN_DISCORD_APP_ID` | Default Discord Application ID for Rich Presence (players can also set one in Settings). |
| `JERN_BACKEND` | URL of your own backend (e.g. `https://api.example.com/v2`). Unset = the account/social features are off and nothing is ever sent. |

## Develop
```
bun run tauri dev          # app with hot reload
bun run typecheck          # tsc
bun run test               # frontend tests (about 3,300 tests)
cd src-tauri && cargo check --locked
```

## Build on GitHub
`.github/workflows/release.yml` builds the `.exe` and `.msi` on a GitHub Windows machine - see README.md.

See also: `ARCHITECTURE.md` (how the code is organised, inherited from the original project) and `FORK.md`.
