# Pocus Framework

A modular Lua framework for building multiplayer game modes and add-ons for FiveM Enhanced.

[Documentation](https://pocus.software/docs/framework) · [Discord](https://discord.pocus.software)

## Installation

The Full txAdmin recipe installs 22 add-ons with the Modern UI. Minimal installs the core alone. Both use fixed revisions from [txAdminRecipe](https://github.com/PocusSoftware/txAdminRecipe). Private repositories require authenticated access.

## Verification

Use Lua 5.5.1 for the generators. From a clean core checkout, run the same checks as CI.

```sh
lua tools/gen_types.lua
lua tools/gen_ecs.lua
lua tools/gen_audio.lua
lua tools/gen_ui.lua
git diff --exit-code
```

LuaLS uses the Lua 5.5 profile. Set `CFX_LUALS_ADDON` to a checkout of [fivem-lls-addon](https://github.com/overextended/fivem-lls-addon) and `CFX_LUALS_PLUGIN` to the absolute path of this checkout’s `.github/luals` directory. Run `lua-language-server --check=. --checklevel=Warning` from the framework root.

Installing add-ons locally can change the generated manifest and ECS types. Keep those changes with the deployment. Verify streaming, collision, UI timing and multiplayer behavior in FiveM Enhanced before release.
