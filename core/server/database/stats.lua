local functions = require('core.server.database.functions')

local GetResourceKvpString = GetResourceKvpString
local SetResourceKvpNoSync = SetResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local SetTimeout = SetTimeout
local json_encode = json.encode
local json_decode = json.decode

---@type table<string, table>
local cache = {}

---@type table<string, true>
local unsaved = {}
local writeScheduled = false

--- Leaderboard group used for the totals over every group.
local GLOBAL_GROUP <const> = 'global'

---@type table<string, true> groups whose kills or deaths changed since the last takeChanged
local changedGroups = {}

---@param license string
---@param data table
local function writeRecord(license, data)
    SetResourceKvpNoSync('stats:' .. license, json_encode(data))
end

local function writeUnsaved()
    writeScheduled = false

    for license in pairs(unsaved) do
        local data = cache[license]
        if data then
            writeRecord(license, data)
        end
        unsaved[license] = nil
    end

    functions.scheduleFlush()
end

---@param license string
local function saveStats(license)
    if not cache[license] then return end

    unsaved[license] = true

    if writeScheduled then return end
    writeScheduled = true
    SetTimeout(0, writeUnsaved)
end

---@param playerName? string
---@return table
local function newRecord(playerName)
    return {
        name = playerName or 'Unknown',
        kills = 0,
        deaths = 0,
        xp = 0,
        wallets = {},
        groups = {},
    }
end

--- Moves the old global `money` field into the ffa wallet. Kills and deaths from before
--- groups existed stay in the global totals only.
---@param license string
---@param data table
local function migrateRecord(license, data)
    if data.wallets == nil then
        data.wallets = { ffa = data.money }
        data.money = nil
        saveStats(license)
    end

    data.groups = data.groups or {}
end

---@param license string
---@param playerName? string
---@return table
local function getStats(license, playerName)
    if not cache[license] then
        local raw = GetResourceKvpString('stats:' .. license)
        local data = raw and json_decode(raw)
        if data then
            cache[license] = data
            migrateRecord(license, data)
        else
            cache[license] = newRecord(playerName)
        end
    end
    return cache[license]
end

---@param license string
---@param playerName string
local function createStats(license, playerName)
    if cache[license] then return end
    if GetResourceKvpString('stats:' .. license) then return end
    cache[license] = newRecord(playerName)
    writeRecord(license, cache[license])
    FlushResourceKvp()
end

---@param license string
local function unloadStats(license)
    if cache[license] then
        writeRecord(license, cache[license])
    end
    unsaved[license] = nil
    cache[license] = nil
end

---@param source integer
local function OnPlayerDropped(source)
    local license = GetLicense(tostring(source))
    if not license then return end
    unloadStats(license)
    FlushResourceKvp()
end

---@class PlayerStats
---@field identifier string
---@field name string
---@field kills integer
---@field deaths integer

---@class StatsDatabase
---@field GLOBAL_GROUP string
---@field AddPlayerDeath fun(source: string|integer, group: string?)
---@field AddPlayerKill fun(source: string|integer, group: string?)
---@field GetPlayerStats fun(source: string|integer, group: string?): PlayerStats
---@field getStats fun(license: string, playerName?: string): table
---@field createStats fun(license: string, playerName: string)
---@field saveStats fun(license: string)
---@field forEach fun(callback: fun(key: string, data: table))
---@field takeChanged fun(): table<string, true>

---@param callback fun(key: string, data: table)
local function forEach(callback)
    functions.iterateKvp('stats:', callback)
end

---@return table<string, true>
local function takeChanged()
    local result = changedGroups
    changedGroups = {}
    return result
end

--- Adds one to `field` in the global totals and, when given, in the group.
---@param source string|integer
---@param group string?
---@param field 'kills'|'deaths'
local function increment(source, group, field)
    source = tostring(source)
    local license = GetLicense(source)
    if not license then return end
    local data = cache[license] or getStats(license, GetPlayerName(source))

    data[field] = (data[field] or 0) + 1
    changedGroups[GLOBAL_GROUP] = true

    if group then
        local groupStats = data.groups[group]
        if not groupStats then
            groupStats = { kills = 0, deaths = 0 }
            data.groups[group] = groupStats
        end

        groupStats[field] = (groupStats[field] or 0) + 1
        changedGroups[group] = true
    end

    saveStats(license)
end

---@param source string|integer
---@param group string?
local function AddPlayerDeath(source, group)
    increment(source, group, 'deaths')
end

---@param source string|integer
---@param group string?
local function AddPlayerKill(source, group)
    increment(source, group, 'kills')
end

--- Global totals, or the totals of one group.
---@param source string|integer
---@param group string?
---@return PlayerStats
local function GetPlayerStats(source, group)
    source = tostring(source)
    local license = GetLicense(source)
    if not license then return { identifier = '', name = 'Unknown', kills = 0, deaths = 0 } end
    local data = cache[license] or getStats(license, GetPlayerName(source))
    local totals = group and data.groups[group] or not group and data or {}
    return {
        identifier = license,
        name = data.name or GetPlayerName(source) or 'Unknown',
        kills = totals.kills or 0,
        deaths = totals.deaths or 0,
    }
end

---@type StatsDatabase
return {
    GLOBAL_GROUP = GLOBAL_GROUP,
    AddPlayerDeath = AddPlayerDeath,
    AddPlayerKill = AddPlayerKill,
    GetPlayerStats = GetPlayerStats,
    getStats = getStats,
    createStats = createStats,
    saveStats = saveStats,
    forEach = forEach,
    takeChanged = takeChanged,
    OnPlayerDropped = OnPlayerDropped,
}
