local functions = require('core.server.database.functions')

local GetResourceKvpString = GetResourceKvpString
local SetResourceKvpNoSync = SetResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local SetTimeout = SetTimeout
local json_encode = json.encode
local json_decode = json.decode

--- Persistent data per mode store and license, e.g. characters, inventory or properties.
--- Every store keeps one record per player at `data:<store>:<license>`.

---@type table<string, table> key -> record
local cache = {}

---@type table<string, table<string, true>> license -> keys of its cached records
local licenseKeys = {}

---@type table<string, true>
local unsaved = {}
local writeScheduled = false

---@param store string
---@param license string
---@return string
local function keyOf(store, license)
    return ('data:%s:%s'):format(store, license)
end

local function writeUnsaved()
    writeScheduled = false

    for key in pairs(unsaved) do
        local data = cache[key]
        if data then
            SetResourceKvpNoSync(key, json_encode(data))
        end
        unsaved[key] = nil
    end

    functions.scheduleFlush()
end

--- The record of a player in a store, an empty table for a new player. Changes are kept
--- only after `save`.
---@param store string
---@param license string
---@return table
local function get(store, license)
    local key = keyOf(store, license)
    local data = cache[key]
    if data then return data end

    local raw = GetResourceKvpString(key)
    data = raw and json_decode(raw) or {}
    cache[key] = data

    local keys = licenseKeys[license]
    if not keys then
        keys = {}
        licenseKeys[license] = keys
    end
    keys[key] = true

    return data
end

--- Writes the record on the next tick, together with every other change made until then.
---@param store string
---@param license string
local function save(store, license)
    local key = keyOf(store, license)
    if not cache[key] then return end

    unsaved[key] = true

    if writeScheduled then return end
    writeScheduled = true
    SetTimeout(0, writeUnsaved)
end

---@param store string
---@param callback fun(key: string, data: table)
local function forEach(store, callback)
    functions.iterateKvp(('data:%s:'):format(store), callback)
end

---@param license string
local function unload(license)
    local keys = licenseKeys[license]
    if not keys then return end

    for key in pairs(keys) do
        if unsaved[key] then
            SetResourceKvpNoSync(key, json_encode(cache[key]))
            unsaved[key] = nil
        end
        cache[key] = nil
    end
    licenseKeys[license] = nil
    FlushResourceKvp()
end

--- Unloads on the next tick, so modes can still save in their `playerLeft`.
---@param source integer
local function OnPlayerDropped(source)
    local license = GetLicense(tostring(source))
    if not license then return end
    SetTimeout(0, function()
        unload(license)
    end)
end

---@class ModeDataDatabase
---@field get fun(store: string, license: string): table
---@field save fun(store: string, license: string)
---@field forEach fun(store: string, callback: fun(key: string, data: table))

return {
    get = get,
    save = save,
    forEach = forEach,
    OnPlayerDropped = OnPlayerDropped,
}
