-- Copy this folder to addons/<name>/ and rename `example` everywhere (folder, name, module
-- paths, locale keys). Nothing else needs editing: the manifest picks the addon up by its folder.
lib.addon.define({
    name = 'example',
    version = '0.1.0',
    type = 'gamemode', -- 'gamemode' | 'ui' | 'map' | 'feature'
    -- Skipped with a log line when one of these is missing or disabled.
    dependencies = { 'economy' },
    -- Loaded first when present, never required.
    optionalDependencies = {},
    -- Registers shared/netevents.lua; run `lua tools/gen_types.lua` afterwards for editor types.
    netevents = true,
    -- Module paths relative to this folder, loaded in order.
    shared = {},
    client = { 'client/main' },
    server = { 'server/main' },
})
