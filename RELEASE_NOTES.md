# Pocus Framework 1.0.0

Released on 19 December 2026 for FiveM Enhanced. Multiplayer playtesting is ongoing.

## Installation and upgrades

Choose **Full** for the framework, 22 standalone add-ons and Modern UI, or **Minimal** for the core alone. Both [txAdmin recipes](https://github.com/PocusSoftware/txAdminRecipe) pin exact commits. The framework source archive contains only the core. Private repositories require authenticated access.

Back up the server configuration and resource KVP data before upgrading. Install into a fresh directory, transfer the configuration and check the selected add-ons. Keep local development symlinks out of production.

## Gameplay and UI

- Modern UI runs independently of the archived native provider. It loads the HUD on demand, sends visible menu rows and supports per-player UI scaling.
- Zombies has endless waves, a persistent personal wave record, server-managed supplies and a weapon shop. Match points appear in the money HUD and stay separate from the player's cash balance.
- Sumo and Car Football request their arenas on mode entry. The FiveM profiler identifies client startup work per add-on.

## Server and development

- The update checker compares installed versions with stable GitHub releases through the central version index. Updates are never installed automatically.
- Weapon purchases require a successful debit. Attachment changes validate the slot and ownership.
- Server events allow 32 attempts per player per second. Callbacks allow 24 and return a rate-limit error for excess requests. Numeric payloads must be finite.
- Development tools use Lua 5.5.1. LuaLS uses the Lua 5.5 profile with FiveM definitions and CfxLua syntax support.

## Remaining playtests

Check join-time performance, HUD readability in Enhanced, and zombie pursuit and arena boundaries across waves. Repeat the multiplayer checks after the client controlling the horde disconnects.
