local Citizen = Citizen
local pcall = pcall
local tostring = tostring

local lib = _G.lib

---@class PocusHooks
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
