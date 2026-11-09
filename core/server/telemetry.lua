local COOLDOWN <const> = 1000 ---@type integer ms
local STACK_WAIT <const> = 50 ---@type integer ms the runtime prints the stack after the error
local ERROR_MARK <const> = 'SCRIPT ERROR'
local CLIENT_TAG <const> = '[client error]'
local SCRIPT_CHANNEL <const> = '^script:([^:]+)$'
local MAX_RESOURCE_LEN <const> = 64
local MAX_TRACE_LEN <const> = 2000 -- matches the client-side cap in lib/client/telemetry.lua
local UNSAFE_CHARS <const> = '[%c\127]' -- control chars incl. ESC (ANSI escapes)

---@class TelemetryError
---@field side 'client'|'server'
---@field resource string
---@field trace string
---@field source? integer player id, client errors only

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

---@param char string
---@return string
local function keepWhitespace(char)
    return (char == '\n' or char == '\t') and char or ''
end

---Clamps client text and strips colour codes and control chars so it can't flood or forge console lines.
---@param text string
---@param maxLen integer
---@param keepNewlines boolean
---@return string
local function sanitize(text, maxLen, keepNewlines)
    text = text:sub(1, maxLen):gsub('%^%d', '')
    return (text:gsub(UNSAFE_CHARS, keepNewlines and keepWhitespace or ''))
end

lib.onServer(lib.SERVER_EVENT.CLIENT_ERROR, function(src, payload)
    if isThrottled(src) then return end

    local resource <const> = sanitize(payload.resource, MAX_RESOURCE_LEN, false)
    local trace <const> = sanitize(payload.trace, MAX_TRACE_LEN, true)

    Citizen.Trace(('^1%s %s (%d) in %s^7\n%s\n'):format(CLIENT_TAG, GetPlayerName(src), src, resource, trace))
    emit({ side = 'client', source = src, resource = resource, trace = trace })
end)

AddEventHandler('playerDropped', function()
    lastSeen[source] = nil
end)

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
