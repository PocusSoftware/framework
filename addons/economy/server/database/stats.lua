local functions = core.db

local GetResourceKvpString = GetResourceKvpString
local SetResourceKvpNoSync = SetResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local SetTimeout = SetTimeout
local json_encode = json.encode
local json_decode = json.decode

---@class EconomyStats
---@field name string
---@field kills integer
---@field deaths integer
---@field xp integer
---@field money? number
---@field wallets table<string, number>
---@field groups table<string, {kills: integer, deaths: integer}>

---@type table<string, EconomyStats>
local cache = {}

---@type table<string, true>
local unsaved = {}
local writeScheduled = false

local GLOBAL_GROUP <const> = 'global'

---@type table<string, true>
local changedGroups = {}

---@type table<string, true>
local pendingGroups = {}

---@param license string
---@param data EconomyStats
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

    for group in pairs(pendingGroups) do
        changedGroups[group] = true
        pendingGroups[group] = nil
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
---@return EconomyStats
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

---@param license string
---@param data EconomyStats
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
---@return EconomyStats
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
    local license = functions.getLicense(source)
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
---@field getStats fun(license: string, playerName?: string): EconomyStats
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

---@param source string|integer
---@param group string?
---@param field 'kills'|'deaths'
local function increment(source, group, field)
    source = tostring(source)
    local license = functions.getLicense(source)
    if not license then return end
    local data = cache[license] or getStats(license, GetPlayerName(source))

    if field == 'kills' then
        data.kills = (data.kills or 0) + 1
    else
        data.deaths = (data.deaths or 0) + 1
    end
    pendingGroups[GLOBAL_GROUP] = true

    if group then
        local groupStats = data.groups[group]
        if not groupStats then
            groupStats = { kills = 0, deaths = 0 }
            data.groups[group] = groupStats
        end

        groupStats[field] = (groupStats[field] or 0) + 1
        pendingGroups[group] = true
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

---@param source string|integer
---@param group string?
---@return PlayerStats
local function GetPlayerStats(source, group)
    source = tostring(source)
    local license = functions.getLicense(source)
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
