local rawPrint = print
local GetConvarInt = GetConvarInt
local convarName = ('%s_debug'):format(lib.resourceName)

lib.debug = GetConvarInt(convarName, 0) == 1

AddConvarChangeListener(convarName, function(name)
    lib.debug = GetConvarInt(name, 0) == 1
end)

_G.print = function(...)
    if lib.debug then
        rawPrint(...)
    end
end
