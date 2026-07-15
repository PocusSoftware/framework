local RegisterNetEvent = RegisterNetEvent
local TriggerClientEvent = TriggerClientEvent
local print = print

local NOTIFY_EVENT <const> = 'pocus_framework:client:notify'

---@class NotifyOptions
---@field title? string
---@field description? string
---@field type? 'success'|'error'|'warning'|'info'
---@field duration? integer

if elib.isServer then
    ---@param source integer
    ---@param options NotifyOptions
    function elib.notify(source, options)
        TriggerClientEvent(NOTIFY_EVENT, source, options)
    end
else
    ---@param options NotifyOptions
    function elib.notify(options)
        print(('[notify:%s] %s%s'):format(
            options.type or 'info',
            options.title or '',
            options.description and (' - ' .. options.description) or ''
        ))
    end

    RegisterNetEvent(NOTIFY_EVENT, elib.notify)
end
