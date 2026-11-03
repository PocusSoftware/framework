_G.lib = {
    resourceName = GetCurrentResourceName(),
    isServer = IsDuplicityVersion(),
}

if not lib.isServer and not IsGameEnhancedVersion() then
    error('pocus_framework requires FiveM Enhanced (Gen9)')
end
