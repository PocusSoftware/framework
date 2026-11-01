-- Copy this folder to addons/<name>/ and rename `example` everywhere (folder, name, module
-- paths, locale keys). Nothing else needs editing: the manifest picks the addon up by its folder.
--
-- Strings go in locales/<lang>.json, en.json is the fallback for every language. Key them under
-- the addon's name. A locales file may also translate keys of core or of other addons, e.g.
-- locales/de.json with `tron` and `settings` strings. A translation-only addon is just an
-- addon.lua with `type = 'locale'` and a locales/ folder: it loads after every other addon, so
-- its strings win. The language is the `pocus:locale` convar, set it with `setr`.
lib.addon.define({
    name = 'example',
    version = '0.1.0',
    type = 'gamemode', -- 'gamemode' | 'ui' | 'map' | 'feature' | 'locale'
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
