--- Reports client script errors to the server (see server/telemetry.lua). Wraps the
--- callbacks a resource registers (events, commands, threads, timeouts), so load it before
--- the resource's own client scripts. Errors from code it doesn't wrap still only show in F8.
local RESOURCE <const> = GetCurrentResourceName()
local EVENT <const> = 'pocus_framework:server:clientError' -- keep in sync with shared/netevents.lua
local MAX_LEN <const> = 2000
local COOLDOWN <const> = 1000 ---@type integer ms

local lastSent = -COOLDOWN ---@type integer

local rawAddEventHandler <const> = AddEventHandler
local rawRegisterNetEvent <const> = RegisterNetEvent
local rawRegisterCommand <const> = RegisterCommand
local rawCreateThread <const> = CreateThread
local rawSetTimeout <const> = SetTimeout

---@param err any
---@return string
local function traceback(err)
    return debug.traceback(type(err) == 'table' and json.encode(err) or tostring(err), 2)
end

---@param trace string
local function report(trace)
    Citizen.Trace(('^1SCRIPT ERROR: %s^7\n'):format(trace))

    local now <const> = GetGameTimer()
    if now - lastSent < COOLDOWN then return end
    lastSent = now

    TriggerServerEvent(EVENT, { resource = RESOURCE, trace = trace:sub(1, MAX_LEN) })
end

local function finish(ok, ...)
    if not ok then return report((...)) end
    return ...
end

---@param fn any
---@return any
local function wrap(fn)
    if type(fn) ~= 'function' then return fn end
    return function(...)
        return finish(xpcall(fn, traceback, ...))
    end
end

_G.AddEventHandler = function(name, fn)
    return rawAddEventHandler(name, wrap(fn))
end

_G.RegisterNetEvent = function(name, fn)
    if fn then return rawRegisterNetEvent(name, wrap(fn)) end
    return rawRegisterNetEvent(name)
end

_G.RegisterCommand = function(name, fn, restricted)
    return rawRegisterCommand(name, wrap(fn), restricted)
end

---@diagnostic disable-next-line: duplicate-set-field
_G.CreateThread = function(fn)
    return rawCreateThread(wrap(fn))
end
Citizen.CreateThread = _G.CreateThread

---@diagnostic disable-next-line: duplicate-set-field
_G.SetTimeout = function(ms, fn)
    return rawSetTimeout(ms, wrap(fn))
end
