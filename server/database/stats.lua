local functions = require('server.database.functions')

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

local changed = true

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

    changed = true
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
    }
end

--- Moves the old global `money` field into the ffa wallet.
---@param license string
---@param data table
local function migrateRecord(license, data)
    if data.wallets == nil then
        data.wallets = { ffa = data.money }
        data.money = nil
        saveStats(license)
    end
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
    changed = true
    FlushResourceKvp()
end

---@param license string
local function unloadStats(license)
    if cache[license] then
        writeRecord(license, cache[license])
        changed = true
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
---@field AddPlayerDeath fun(source: string)
---@field AddPlayerKill fun(source: string)
---@field GetPlayerStats fun(source: string): PlayerStats
---@field getStats fun(license: string, playerName?: string): table
---@field createStats fun(license: string, playerName: string)
---@field saveStats fun(license: string)
---@field forEach fun(callback: fun(key: string, data: table))
---@field takeChanged fun(): boolean

---@param callback fun(key: string, data: table)
local function forEach(callback)
    functions.iterateKvp('stats:', callback)
end

---@return boolean
local function takeChanged()
    local result = changed
    changed = false
    return result
end

---@param source string
local function AddPlayerDeath(source)
    local license = GetLicense(source)
    if not license then return end
    local data = cache[license] or getStats(license, GetPlayerName(source))
    data.deaths = (data.deaths or 0) + 1
    saveStats(license)
end

---@param source string
local function AddPlayerKill(source)
    local license = GetLicense(source)
    if not license then return end
    local data = cache[license] or getStats(license, GetPlayerName(source))
    data.kills = (data.kills or 0) + 1
    saveStats(license)
end

---@param source string
---@return PlayerStats
local function GetPlayerStats(source)
    local license = GetLicense(source)
    if not license then return { identifier = '', name = 'Unknown', kills = 0, deaths = 0 } end
    local data = cache[license] or getStats(license, GetPlayerName(source))
    return {
        identifier = license,
        name = data.name or GetPlayerName(source) or 'Unknown',
        kills = data.kills or 0,
        deaths = data.deaths or 0,
    }
end

---@type StatsDatabase
return {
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
