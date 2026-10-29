local RegisterNetEvent = RegisterNetEvent
local TriggerClientEvent = TriggerClientEvent

local NOTIFY_EVENT <const> = 'pocus_framework:client:notify'

---@class NotifyOptions
---@field title? string
---@field description? string
---@field type? 'success'|'error'|'warning'|'info'
---@field duration? integer

if lib.isServer then
    ---@param source integer
    ---@param options NotifyOptions
    function lib.notify(source, options)
        TriggerClientEvent(NOTIFY_EVENT, source, options)
    end
else
    --- Shown by the UI pack, `lib.ui` is set up later but before anything can notify.
    ---@param options NotifyOptions
    function lib.notify(options)
        lib.ui.notify(options)
    end

    RegisterNetEvent(NOTIFY_EVENT, lib.notify)
end
