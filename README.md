# Pocus Framework

A modular framework for FiveM Enhanced, focused on performance and Developer Experience.

## Add-on integration

Use `options` for public game settings. Core syncs them to players. Put server-only configuration in `extensions` under the name of the add-on that consumes it. For example, a mode using Economy can register these fields.

```lua
extensions = {
    economy = {
        wallet = 'ffa',
        rewards = { kill = { xp = { min = 10, max = 30 } } },
    },
},
```

This replaces the top-level `economy` and `rewards` fields. Economy also accepts the old fields when loaded before the mode. Declare it as an optional dependency when using its settings.

### Shared Lua helpers

Build lookups once when a list changes. Both helpers return ordinary Lua tables.

```lua
local teams = lib.indexBy({ { id = 'a', label = 'Red' }, { id = 'b', label = 'Blue' } }, 'id')
local members = lib.set({ 17, 42 })
if members[player] then print(teams.a.label) end
```

`lib.indexBy(rows, field)` keeps references to the original rows. A missing field raises an error and the last row wins for duplicate keys. Rebuild the index when keys change.

`lib.readonly(data)` gives a live, shallow view of a plain table. It supports indexing, length, `ipairs` and `pairs`. Ordinary writes raise an error. Nested tables remain mutable. Use the original table for serialization and raw operations such as `next`. Strict ECS worlds use these views for protected columns and read-only resources. Normal worlds use direct table access.

```lua
local cooldown = lib.cooldown(5000)

lib.hook.on('player:dropped', function(src)
    cooldown:clear(src)
end)

local function tryAction(src, action)
    if not cooldown:use(src, action) then return false end
    return true
end
```

Cooldowns use milliseconds and run no background tasks. `use(key, action)` consumes a ready cooldown and returns a boolean. Omit the action for a single timer per key. `ready` and `remaining` only check the timer. `reset(key, action)` removes one timer and `clear(key)` removes all timers for that key.

To count progress time only when an action succeeds, capture `local left, startedAt = cooldown:remaining(key)` before starting. If `left` is zero and the action succeeds, call `cooldown:use(key, nil, startedAt)`. Validate multiplayer actions independently on the server.

Run `lua tools/test_lib.lua` from the repository root to test these helpers.

### ECS component views

Run `lua tools/gen_ecs.lua` from the repository root after changing an ECS component. It reads literal component names and field tables from the core and add-ons without running their code. Commit the generated `types/ecs.lua` with the change. LuaLS uses the component name to infer the columns returned by `ctx.view`. For example, `sumo.Fighter` has integer `color` and `wins` columns.

Inside a system that declares `sumo.Fighter` in `reads` or `writes` and requires it in `query.with`, fetch the view once before the loop.

```lua
local fighters = ctx.view(sumo.Fighter)
local entities, count in ctx
local wins, slot in fighters

local total = 0
for i = 1, count do
    local fighter = entities[i]
    total = total + wins[slot[fighter]]
end
```

`entities[i]` is an entity ID. Each component has its own `slot` table mapping IDs to rows. Use the slot from the same view as the column and look it up again after structural changes. Use `ctx.set` for tracked or indexed writes. For a single lookup, `ctx.read(fighter, sumo.Fighter, 'wins')` is also available.

### Server hooks

Register listeners with `lib.hook.on`. The table lists arguments in call order.

| Hook | Arguments | When it runs |
| --- | --- | --- |
| `gamemode:registered` | `mode, data` | Once per registration, with the mode and original registration data |
| `game:death` | `gameId, mode, victim, killer` | On a death. Only a credited enemy kill supplies a killer |
| `game:won` | `gameId, mode, winner` | Once per distinct winner still in the game, before results |
| `game:result` | `gameId, mode, player, extensions` | Once per recipient, before the result is sent |
| `game:playerLeft` | `gameId, mode, player` | When a player leaves, including a disconnect |
| `game:destroyed` | `gameId, mode` | At teardown, including games without a results screen |

Migrate listeners from `game:reward` to `game:death` and `game:won`. Write only the recipient's display data into your key in the fresh `game:result` table. Keep server settings private. The client receives `GAME_RESULT` with `outcome`, `label`, optional `position` and optional `extensions`. Custom UIs should read `payload.extensions?.economy` for XP and money and handle missing rewards. Upgrade client and server resources together.

### Locales, UI and assets

- Put feature strings in `addons/<name>/locales/en.json`. Use a unique key prefix. Other languages fall back to English. Locale add-ons can override translations.
- Choose a UI with `setr pocus:ui "native"` or use `"none"` for the built-in fallbacks. The bundled native provider opts in when the setting is absent.
- Place map assets in `stream_enhanced/<name>/`. The manifest discovers `.ytyp` files there. Put wave packs in `addons/<name>/audio/<bank>/` and sound metadata in `addons/<name>/audio/`. The manifest includes `.awc` and `.dat54.rel` files.
- `pocus:addons:disabled` skips add-on startup. To exclude assets from a distribution, omit the corresponding asset folders.

Run `lua tools/gen_audio.lua` from the repository root after adding, renaming or removing an audio bank or sound metadata file. The script uses `find` and updates only the marked block in `fxmanifest.lua`. Each bank directory gets one mount, even when it contains multiple wave packs. The generated manifest ships with the resource, so players and server operators can use the bundle as distributed.

## License

Pocus Framework is source-available (not open source) under the [Pocus Community License 1.0](https://github.com/PocusSoftware/license) or any later version.

In short (the `LICENSE` file is what counts):

- You may use, run, read, change and fork it for free.
- You may not sell it, put it behind a paywall, or charge players for access to a server that runs it.
- You may not charge for anything it provides, such as its game modes, perks or queue priority.
- If you share a changed version, it must stay under this license, with full readable source code.
- Addons you make yourself are yours. You may sell them, charge for access or perks within them, and keep them private, as long as payments give no access to or advantage in what Pocus Framework provides.
- You may not use it to train AI models. Pocus Software reserves text and data mining for AI training under Article 4(3) of Directive (EU) 2019/790 and Section 44b(3) UrhG.
- A fork released as its own project needs its own name. See [NAME_POLICY.md](NAME_POLICY.md).

For other permissions, including commercial use, contact info@pocus.software.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Every pull request needs the Contributor Agreement accepted.

## Security

See [SECURITY.md](SECURITY.md).
