local Citizen = Citizen
local pcall = pcall
local tostring = tostring

local lib = _G.lib

--- In-process hooks between core and addons. Core announces what happened (a death, a reward
--- due, a scoreboard row) and whichever addons are loaded react, so core never has to know
--- which addons exist. Handlers run in registration order; one that errors is logged and
--- skipped so an addon can't break the core flow that emitted the hook.
local hook = {}
lib.hook = hook

---@type table<string, function[]>
local handlers = {}

---@param name string
---@param handler function
function hook.on(name, handler)
    local list = handlers[name]
    if not list then
        list = {}
        handlers[name] = list
    end
    list[#list + 1] = handler
end

---@param name string
---@param ... any
function hook.emit(name, ...)
    local list = handlers[name]
    if not list then return end

    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then
            Citizen.Trace(('[hook] %s handler %d failed: %s\n'):format(name, i, tostring(err)))
        end
    end
end
