local rawPrint = print
lib.log = rawPrint
local convarName = ('%s_debug'):format(lib.resourceName)

local function noop() end

local function updateDebug()
    lib.debug = GetConvarBool(convarName, false)
    _G.print = lib.debug and rawPrint or noop
end

AddConvarChangeListener(convarName, function()
    updateDebug()
end)

updateDebug()
