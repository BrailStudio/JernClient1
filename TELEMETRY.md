# Telemetry

Jern Client collects **no** usage statistics and sends none. The statistics code inherited from the original project is
permanently switched off (`src/lib/telemetry.ts`) and every request to a hosted backend is refused in
`src-tauri/src/engine/accounts/jern.rs` unless you build with your own `JERN_BACKEND`.

The launcher still contacts, when you use the matching feature: Mojang and Microsoft (game files, sign-in), Modrinth,
CurseForge (through a public mirror), Adoptium (Java), and Discord (only if Rich Presence is on and an Application ID
is set).
