# Pocus Framework

A modular Lua framework for building multiplayer game modes and add-ons for FiveM Enhanced.

[Documentation](https://pocus.software/docs/framework) · [Discord](https://discord.pocus.software)

## Installation

The Full txAdmin recipe installs 22 add-ons with the Modern UI. Minimal installs the core alone. Both use fixed revisions from [txAdminRecipe](https://github.com/PocusSoftware/txAdminRecipe). Private repositories require authenticated access. For local development, use `lua tools/workspace.lua add <name>` to link a standalone add-on from the sibling workspace.

## Verification

Run the following checks at the framework root with Lua 5.4.

```sh
lua tools/test_lib.lua
lua tools/test_updates.lua
lua tools/test_client_performance.lua
lua tools/test_server_guards.lua
sh tools/test_workspace.sh
```

The integration job uses the add-on revisions in [tools/test_addons.json](tools/test_addons.json). Run the Full tests locally while the repositories are private. Publish the add-ons before making the framework public. The integration job starts automatically on framework publication and subsequent public pushes using the workflow token. Keep these pins in sync with the Full recipe when changing a tested add-on. In a Full workspace, run the following additional checks.

```sh
lua tools/test_server_guards.lua full
lua tools/test_client_performance.lua full
lua tools/test_zombies.lua full
```

These checks use simulated natives. Verify streaming, collision, UI timing and multiplayer behavior in FiveM Enhanced before release.
