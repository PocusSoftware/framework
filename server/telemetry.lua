--- Collects script errors from every client (sent by lib/client/telemetry.lua) and from the
--- server console, and hands each one to 'pocus_framework:telemetry:error' listeners.
local COOLDOWN <const> = 1000 ---@type integer ms
local STACK_WAIT <const> = 50 ---@type integer ms the runtime prints the stack after the error
local ERROR_MARK <const> = 'SCRIPT ERROR'
local CLIENT_TAG <const> = '[client error]'
local SCRIPT_CHANNEL <const> = '^script:([^:]+)$' -- script:<resource>:warning is skipped

---@class TelemetryError
---@field side 'client'|'server'
---@field resource string
---@field trace string
---@field source? integer player id, client errors only

--- Last report per player id (client) or resource name (server), so one erroring loop
--- can't flood the log, and a listener that errors itself can't feed back into this.
local lastSeen = {} ---@type table<integer|string, integer>

---@param key integer|string
---@return boolean
local function isThrottled(key)
    local now <const> = GetGameTimer()
    if now - (lastSeen[key] or -COOLDOWN) < COOLDOWN then return true end
    lastSeen[key] = now
    return false
end

---@param entry TelemetryError
local function emit(entry)
    TriggerEvent('pocus_framework:telemetry:error', entry)
end

lib.onServer(lib.SERVER_EVENT.CLIENT_ERROR, function(src, payload)
    if isThrottled(src) then return end

    -- Citizen.Trace, not print: lib/shared/debug.lua turns print off unless debug is on.
    Citizen.Trace(('^1%s %s (%d) in %s^7\n%s\n'):format(
        CLIENT_TAG, GetPlayerName(src), src, payload.resource:sub(1, 64), payload.trace
    ))
    emit({ side = 'client', source = src, resource = payload.resource, trace = payload.trace })
end)

AddEventHandler('playerDropped', function()
    lastSeen[source] = nil
end)

-- The console listener gets every line the server prints, in order, on the main thread.
-- GET_CONSOLE_BUFFER would need polling and diffing a 1500 line buffer to find new ones.
---@type { resource: string, text: string }?
local pending

local function flush()
    local entry <const> = pending
    if not entry then return end
    pending = nil

    if isThrottled(entry.resource) then return end
    emit({ side = 'server', resource = entry.resource, trace = entry.text })
end

RegisterConsoleListener(function(channel, message)
    local resource <const> = channel:match(SCRIPT_CHANNEL)
    if not resource then return end

    local text <const> = message:gsub('%^%d', '')
    if text:find(CLIENT_TAG, 1, true) then return end

    if text:find(ERROR_MARK, 1, true) then
        flush()
        pending = { resource = resource, text = text }
        SetTimeout(STACK_WAIT, flush)
    elseif pending and pending.resource == resource and (text:find('^%s*>') or text:find('^stack traceback')) then
        pending.text = pending.text .. text
    end
end)
