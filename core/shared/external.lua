local error = error
local pairs = pairs
local type = type

local lib = _G.lib

local GAME_CHANGED_EVENT <const> = 'pocus_framework:gameChanged'
local MAX_DEPTH <const> = 4
local LIB_KEYS <const> = { 'ui', 'sounds', 'voice', 'playerName' }
local COPIED <const> = { string = true, number = true, boolean = true, vector2 = true, vector3 = true, vector4 = true }

---@type table<string, table>?
local roots
---@type table<string, string[]>
local keysByPath = {}

---@return table<string, table>
local function getRoots()
    if roots then return roots end

    ---@type table<string, function|table>
    local shared = {}
    for i = 1, #LIB_KEYS do
        shared[LIB_KEYS[i]] = lib[LIB_KEYS[i]]
    end
    roots = { core = core, lib = shared }
    return roots
end

---@param path string
---@return string[]
local function splitPath(path)
    local keys = keysByPath[path]
    if keys then return keys end

    keys = {}
    for key in path:gmatch('[^.]+') do
        keys[#keys + 1] = key
    end
    keysByPath[path] = keys
    return keys
end

---@param path string
---@return function|table|string|number|boolean|nil
local function resolve(path)
    ---@type function|table|string|number|boolean|nil
    local node = getRoots()
    local keys <const> = splitPath(path)
    for i = 1, #keys do
        if type(node) ~= 'table' then return nil end
        local values = node --[[@as table<string, any>]]
        node = values[keys[i]] --[[@as function|table|string|number|boolean|nil]]
    end
    return node
end

---@param node table<string|integer, any>
---@param prefix string
---@param depth integer
---@param functions string[]
---@return table values
local function describe(node, prefix, depth, functions)
    ---@type table<string|integer, any>
    local values = {}
    for key, value in pairs(node) do
        local kind <const> = type(value)
        if type(key) ~= 'string' then
            if COPIED[kind] then values[key] = value end
        elseif kind == 'function' then
            functions[#functions + 1] = prefix .. key
        elseif kind == 'table' then
            if depth < MAX_DEPTH then
                values[key] = describe(value, prefix .. key .. '.', depth + 1, functions)
            end
        elseif COPIED[kind] then
            values[key] = value
        end
    end
    return values
end

exports('call', function(path, ...)
    local fn <const> = resolve(path)
    if type(fn) ~= 'function' then error(('no api function %s'):format(path), 2) end
    return fn(...)
end)

exports('describeApi', function()
    local functions = {}
    ---@type table<string|integer, any>
    local values <const> = describe(getRoots(), '', 1, functions)
    return { functions = functions, values = values }
end)

if not lib.isServer then
    lib.onCache('game', function(game, previous)
        TriggerEvent(GAME_CHANGED_EVENT, game, previous)
    end)
end
