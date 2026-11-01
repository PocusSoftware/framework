lib.addon.define({
    name = 'ui_native',
    type = 'ui',
    -- GTA's own scaleforms, timer bars, sounds, menus and overhead tags. Registers as the UI
    -- pack when `pocus:ui` is `native`, the default.
    -- After economy when present, for its level formula on the rank bars.
    optionalDependencies = { 'economy' },
    client = { 'client/main' },
})
