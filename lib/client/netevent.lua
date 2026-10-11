local TriggerServerEvent = TriggerServerEvent

local lib = _G.lib

-- Typed through the overloads in types/netevents.lua, so no annotations here.
---@diagnostic disable-next-line: duplicate-set-field
function lib.emitServer(name, payload)
    TriggerServerEvent(name, payload)
end
