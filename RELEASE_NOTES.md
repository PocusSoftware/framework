# Pocus Framework 1.0.0

Unreleased. FiveM Enhanced playtesting is pending.

## Installation and upgrades

Full installs 22 standalone add-ons. Minimal installs only the core. Back up your server configuration and resource KVP data before upgrading. Assemble a fresh installation and transfer your configuration deliberately. Remove duplicate bundled add-ons and keep local development symlinks out of production.

## Changes

- Modern UI is the default in Full and runs independently of the archived native provider. The HUD loads on demand and menus send only visible rows.
- Sumo and Car Football request their arenas on mode entry. The FiveM profiler identifies client startup work per add-on.
- Zombies includes a survival shop, finite ammo and server-managed supplies.
- The server checks published versions through a central release index. No automatic updates are installed.
- Weapon purchases require a successful debit. Attachment changes validate the slot and ownership.
- Server event registrations accept 32 attempts per player per one-second window. Callback registrations accept 24. Excess callbacks return a rate-limit error. Numeric payloads must be finite.
