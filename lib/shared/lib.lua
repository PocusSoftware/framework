_G.lib = {
    resourceName = GetCurrentResourceName(),
    isServer = IsDuplicityVersion(),
}

-- TEMP: we have no proper place for this yet. It's a client side native.
if not lib.isServer and not IsGameEnhancedVersion() then
    error('pocus_framework requires FiveM Enhanced (Gen9)')
end
