local GetCurrentResourceName = GetCurrentResourceName

local frameworkState = {
    resourceName = GetCurrentResourceName(),
    moduleCache = {},
    moduleState = {},
    registries = {},
    cacheListeners = {},
}

_G.elib = {
    __framework = frameworkState,
}
