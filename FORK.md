# Jern Client - changes from the original, and what still needs you

Jern Client is a fork of [Millida Launcher](https://github.com/millida/launcher) (GPL-3.0-only). This file lists what
was changed (GPL requires saying so) and what you must do before releasing.

## What was changed
**Identity** - name, window title, executable, bundle identifier (`dev.jern.client`), deep-link scheme (`jern://`),
environment variables (`JERN_*`), icons, logo, favicon, hero image, wallpapers, cape texture, the nine alternate app
icons (all generated from your logo with `tools/brand-assets.py`), installer language (English only), version `1.0.0`.

**Added / changed behaviour**
- Modpack **Install** opens a version picker (Modrinth-style: Minecraft version filter, release/beta/alpha filter,
  loaders, downloads, date) instead of installing automatically.
- Discord Rich Presence: the on/off switch already existed; added a **Discord Application ID** field in Settings, removed
  the buttons that pointed at the original project's website, and removed the original's application id.
- Windows installers: **NSIS `.exe` and `.msi`**; build-and-release workflow for GitHub Actions.

**Removed / switched off (they depended on the original project's servers, accounts or keys)**
- Usage statistics (telemetry): permanently off, no request is ever made.
- Self-update: off (it would have installed the original launcher). The updater plugin config has no key or server.
- The original's Microsoft Azure application id: **removed** - you must register your own (below).
- The original's Discord application id: removed.
- The bundled cosmetics mod served from the original's CDN: never installed.
- The original's website installer, signing configuration, release scripts, promo media and screenshots.
- **The Jern/Millida web account is gone.** The original app would not open without signing in to its own website
  account (the first screen was that sign-in; Microsoft/offline came only afterwards). Jern Client opens as soon as there
  is a game account: the first screen is now "Game account" (Microsoft licence or offline nickname). Entry rule in
  `src/App.tsx` (`decide`), screen in `src/screens/Login.tsx`.
- The original's AI assistant "Milli" (needs its servers): its dock is not mounted. Its code and pixel art are still in
  the source (`src/components/milli/`, 119 files mention it) - the mascot is part of the original's brand, so plan to
  remove or replace it.
- Screens: Premium, Plus, Servers, Rubies (store), Friends, Top, Chat, Hosting, PvP are removed from the menu.
  Their code is still in the source; they are unreachable (`HIDDEN_SCREENS` in `src/state/ui.ts`).
- Every call to the hosted backend is refused in `src-tauri/src/engine/accounts/jern.rs` (`api_url`) unless you build
  with `JERN_BACKEND=https://your-server/v2`. Other hard-coded hosts of the original were renamed to
  `*.jern.invalid`, a reserved name that can never resolve, so nothing reaches the original's servers.

## What does NOT work (yet)
- Web accounts, friends, chat, party voice, hosting, store, ranking, skin service, server rating, the Milli assistant.
- Ely.by sign-in (the original had already removed it; custom authlib servers are in the code but have no UI).
- Automatic updates: install a newer installer over the old one; game data is kept (it lives outside the install folder).
- CurseForge works only through the public mirror `api.curse.tools` (the original's own proxy is gone).
- Some artwork from the original remains inside `public/` (server mode art, lobby, store, season, catalog images,
  block icons, chests, currency). These are not logos but they are the original authors' images; replace any that you
  care about, especially ones showing text or the original's name.
- Translations: new texts are in English in every language until someone translates them.

## Before you publish
1. **Microsoft sign-in** (without this only offline accounts work):
   1. Azure portal -> *App registrations* -> *New registration*. Supported account types: *Accounts in any
      organizational directory and personal Microsoft accounts*.
   2. *Authentication* -> *Advanced settings* -> **Allow public client flows: Yes**.
   3. Copy the *Application (client) ID*.
   4. Microsoft requires new applications to be approved for the Minecraft API:
      request access through the form at https://aka.ms/AppRegInfo, otherwise Mojang answers "Invalid app registration".
   5. Build with `JERN_MS_CLIENT_ID=<id>` (GitHub: repository variable `JERN_MS_CLIENT_ID`).
2. **Discord Rich Presence**: https://discord.com/developers/applications -> *New Application* named "Jern Client",
   *Rich Presence -> Art Assets*: upload your logo as an asset named `logo`. Put the Application ID in the repository
   variable `JERN_DISCORD_APP_ID` (or paste it in Settings at runtime).
3. **Replace `YOUR-GITHUB-NAME`** everywhere with your GitHub user/organization:
   `grep -rn YOUR-GITHUB-NAME .` (links, updater placeholder, `package.json`).
4. **Code signing** is not configured: Windows SmartScreen shows "unknown publisher" until you sign the installers.
5. To enable the updater later: `bunx tauri signer generate`, put the public key into
   `src-tauri/tauri.conf.json` (`plugins.updater.pubkey`), flip `UPDATES_ENABLED` in `src/lib/updater.ts` and
   `services_enabled()` handling in `selfupdate.rs`/`background.rs` for your own update server.

## License obligations you inherit
Jern Client stays **GPL-3.0-only**. Keep `LICENSE`, `NOTICE`, `THIRD-PARTY.md` and `TRADEMARK.md`. If you distribute
builds, you must also offer the corresponding source code (this repository) and keep the change list above.

## How auto-update works (and how to switch it on)
It is **off** in this build, because the original pointed at its own servers and would have replaced Jern Client with
the original launcher. The mechanism, using the Tauri updater plugin that is already in the app:

1. On start (and now and then) the app downloads a small file `latest.json` from the address in
   `plugins.updater.endpoints` (`src-tauri/tauri.conf.json`). It lists the newest version, a download link for the
   installer and that installer's signature.
2. If that version is higher than the running one, the app offers the update, downloads the installer and checks the
   signature against the **public key** in `plugins.updater.pubkey`. A file not signed with your private key is rejected.
3. On Windows it then runs the new installer ("passive" mode), the app restarts. Only the program files are replaced:
   game data, settings and accounts live in your user profile (the game folder you chose), outside the install folder.

To enable it on GitHub:
1. `bunx tauri signer generate -w jern.key` - gives a private key file and a public key. Keep the private key secret.
2. Put the public key in `plugins.updater.pubkey`; replace `YOUR-GITHUB-NAME` in the endpoint.
3. Add repository secrets `TAURI_SIGNING_PRIVATE_KEY` (the key's content) and `TAURI_SIGNING_PRIVATE_KEY_PASSWORD`.
4. Set `bundle.createUpdaterArtifacts` to `true` (see `src-tauri/tauri.release.conf.json`), and extend the workflow so
   the release also gets the `.sig` files and a generated `latest.json`.
5. Turn the checks on in code: `updatesEnabled` in `src/lib/updater.ts`, and the `services_enabled()` guard in
   `check_update` (`src-tauri/src/background.rs`) - give the updater its own switch instead of reusing the backend one.
Until then, users update by installing a newer installer over the old one; their data is kept.
