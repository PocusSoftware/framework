_G.lib = {
    resourceName = GetCurrentResourceName(),
    isServer = IsDuplicityVersion(),
}

-- TEMP: we have no proper place for this yet. It's a client side native.
if not lib.isServer and not IsGameEnhancedVersion() then
    error('pocus_framework requires FiveM Enhanced (Gen9)')
end

-- TEMP: ox_lib removed as dependency. Any lib.* key not implemented by our own lib
-- (leftover ox_lib call) logs its call site instead of erroring.
setmetatable(_G.lib, {
    __index = function(_, key)
        return function()
            local info = debug.getinfo(2, 'Sl')
            print(('^1[ox_lib removed] lib.%s called from %s:%s, not implemented^7'):format(key, info.source, info.currentline))
        end
    end,
})
