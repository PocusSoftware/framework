lib.addon.define({
    name = 'menu_weaponshop',
    type = 'ui',
    -- The weapon shop menu (F6) over lib.weaponshop. Remove it to bring your own.
    dependencies = { 'weaponshop' },
    client = { 'client/main' },
})
