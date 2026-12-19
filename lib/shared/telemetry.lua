if IsDuplicityVersion() then return end

local EVENT <const> = 'pocus_framework:server:clientError'
local MAX_LEN <const> = 2000
local COOLDOWN <const> = 1000 ---@type integer
local STACK_WAIT <const> = 50 ---@type integer
local ERROR_MARK <const> = 'SCRIPT ERROR'

local lastSent = -COOLDOWN ---@type integer

local rawTrace <const> = Citizen.Trace
local rawAddEventHandler <const> = AddEventHandler
local rawRegisterNetEvent <const> = RegisterNetEvent
local rawRegisterCommand <const> = RegisterCommand
local rawCreateThread <const> = CreateThread
local rawSetTimeout <const> = SetTimeout
local rawCitizenSetTimeout <const> = Citizen.SetTimeout
local rawAddStateBagChangeHandler <const> = AddStateBagChangeHandler

---@param err any
---@return string
local function describe(err)
    if type(err) ~= 'table' then return tostring(err) end
    local ok <const>, encoded <const> = pcall(json.encode, err)
    return ok and encoded or tostring(err)
end

---@param err any
---@return string
local function traceback(err)
    return debug.traceback(describe(err), 2)
end

---@param trace string
local function send(trace)
    local now <const> = GetGameTimer()
    if now - lastSent < COOLDOWN then return end
    lastSent = now

    TriggerServerEvent(EVENT, { resource = lib.cache.resource, trace = trace:sub(1, MAX_LEN) })
end

---@param trace string
local function report(trace)
    rawTrace(('^1%s: %s^7\n'):format(ERROR_MARK, trace))
    send(trace)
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

---@type string?
local pending

local function flush()
    local text <const> = pending
    if not text then return end
    pending = nil
    send(text)
end

---@param ... any
local function trace(...)
    rawTrace(...)

    local message <const> = ...
    if type(message) ~= 'string' then return end

    ---@type string
    local text <const> = message:gsub('%^%d', '')
    if text:find(ERROR_MARK, 1, true) then
        flush()
        pending = text
        rawSetTimeout(STACK_WAIT, flush)
    elseif pending and (text:find('^%s*>') or text:find('^stack traceback')) then
        pending = pending .. text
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

_G.AddStateBagChangeHandler = function(keyFilter, bagFilter, fn)
    return rawAddStateBagChangeHandler(keyFilter, bagFilter, wrap(fn))
end

---@diagnostic disable-next-line: duplicate-set-field
_G.CreateThread = function(fn)
    return rawCreateThread(wrap(fn))
end
Citizen.CreateThread = _G.CreateThread
Citizen.RawCreateThread = rawCreateThread

---@diagnostic disable-next-line: duplicate-set-field
_G.SetTimeout = function(ms, fn)
    return rawSetTimeout(ms, wrap(fn))
end

---@diagnostic disable-next-line: duplicate-set-field
Citizen.SetTimeout = function(ms, fn)
    return rawCitizenSetTimeout(ms, wrap(fn))
end

Citizen.Trace = trace
