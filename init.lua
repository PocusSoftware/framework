local FRAMEWORK <const> = 'pocus_framework'
local NOTIFY_EVENT <const> = 'pocus_framework:client:notify'
local GAME_CHANGED_EVENT <const> = 'pocus_framework:gameChanged'

local SHARED <const> = { 'telemetry', 'lib', 'tables', 'cooldown', 'tick', 'cache', 'callback', 'command', 'debug', 'locale', 'require', 'netevent', 'hook' }
local SERVER <const> = { 'ace', 'colshapes', 'cron', 'state' }
local CLIENT <const> = { 'keybinds', 'loop', 'points', 'progressbar' }

if GetCurrentResourceName() == FRAMEWORK then
    error('init.lua is for other resources, pocus_framework loads its lib from fxmanifest.lua')
end

if GetResourceState(FRAMEWORK) ~= 'started' then
    error(('%s must be started before %s'):format(FRAMEWORK, GetCurrentResourceName()))
end

local isServer <const> = IsDuplicityVersion()

---@param side string
---@param names string[]
local function include(side, names)
    for i = 1, #names do
        local path <const> = ('lib/%s/%s.lua'):format(side, names[i])
        local source <const> = LoadResourceFile(FRAMEWORK, path)
        if not source then error(('%s is missing %s'):format(FRAMEWORK, path)) end

        local chunk <const>, err <const> = load(source, ('@@%s/%s'):format(FRAMEWORK, path))
        if not chunk then error(err) end
        chunk()
    end
end

include('shared', SHARED)
include(isServer and 'server' or 'client', isServer and SERVER or CLIENT)

---@class FrameworkExports
---@field describeApi fun(self: FrameworkExports): {values: table<string, table<string, any>>, functions: string[]}
---@field call fun(self: FrameworkExports, path: string, ...): ...
---@field getCurrentGame fun(self: FrameworkExports): ClientPayload.GameState?

---@type FrameworkExports
local framework <const> = exports[FRAMEWORK]
local api <const> = framework:describeApi()
local roots <const> = api.values
local functions <const> = api.functions

for i = 1, #functions do
    local path <const> = functions[i]
    ---@type table<string, any>, string?
    local node, last = roots, nil
    for key in path:gmatch('[^.]+') do
        if last then
            local child = node[last]
            if not child then
                child = {}
                node[last] = child
            end
            node = child
        end
        last = key
    end
    node[last] = function(...)
        return framework:call(path, ...)
    end
end

---@type table<string, any>
local lib <const> = rawget(_G, 'lib')

for key, value in pairs(roots.lib or {}) do
    lib[key] = value
end

rawset(_G, 'core', roots.core or {})

if isServer then
    lib.notify = function(source, options)
        TriggerClientEvent(NOTIFY_EVENT, source, options)
    end
else
    lib.notify = function(options)
        lib.ui.notify(options)
    end

    lib.cache.set('game', framework:getCurrentGame())

    AddEventHandler(GAME_CHANGED_EVENT, function(game)
        lib.cache.set('game', game)
    end)
end
