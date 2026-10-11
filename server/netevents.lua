--- Payload shapes for client to server net events, checked by lib.onServer.
--- tools/gen_types.lua turns this file into types/netevents.lua for the editor.
--- A field type ending in `?` is optional. Keep this file plain Lua 5.4.
return {
    ['pocus_framework:server:recoilToggled'] = {
        class = 'RecoilToggle',
        fields = { enabled = 'boolean' },
    },
    ['pocus_framework:server:setCustomBucket'] = {
        class = 'CustomBucketRequest',
        fields = { bucket = 'number' },
    },
}
