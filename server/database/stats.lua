---@type table<string, table>
local cache = {}

---@param prefix string
---@param callback fun(key: string, data: table)
local function iterateKvp(prefix, callback)
    local handle = StartFindKvp(prefix)
    if handle == -1 then return end
    repeat
        local key = FindKvp(handle)
        if key then
            local raw = GetResourceKvpString(key)
            if raw then
                local data = json.decode(raw)
                if data then callback(key, data) end
            end
        end
    until not key
    EndFindKvp(handle)
end

---@param license string
---@param playerName? string
---@return table
local function getStats(license, playerName)
    if not cache[license] then
        local raw = GetResourceKvpString('stats:' .. license)
        cache[license] = raw and json.decode(raw) or {
            name = playerName or 'Unknown',
            kills = 0,
            deaths = 0,
            money = 2000,
            xp = 0,
        }
    end
    return cache[license]
end

---@param license string
---@param playerName string
local function createStats(license, playerName)
    if cache[license] then return end
    if GetResourceKvpString('stats:' .. license) then return end
    cache[license] = {
        name = playerName or 'Unknown',
        kills = 0,
        deaths = 0,
        money = 2000,
        xp = 0,
    }
    SetResourceKvpNoSync('stats:' .. license, json.encode(cache[license]))
    FlushResourceKvp()
end

---@param license string
local function saveStats(license)
    if cache[license] then
        SetResourceKvpNoSync('stats:' .. license, json.encode(cache[license]))
        FlushResourceKvp()
    end
end

---@param license string
local function unloadStats(license)
    if cache[license] then
        SetResourceKvpNoSync('stats:' .. license, json.encode(cache[license]))
    end
    cache[license] = nil
end

AddEventHandler('playerDropped', function()
    local license = GetLicense(tostring(source))
    if not license then return end
    unloadStats(license)
    FlushResourceKvp()
end)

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
---@field iterateKvp fun(prefix: string, callback: fun(key: string, data: table))

---@param source string
local function AddPlayerDeath(source)
    local license = GetLicense(source)
    if not license then return end
    local data = getStats(license, GetPlayerName(source))
    data.deaths = (data.deaths or 0) + 1
    saveStats(license)
end

---@param source string
local function AddPlayerKill(source)
    local license = GetLicense(source)
    if not license then return end
    local data = getStats(license, GetPlayerName(source))
    data.kills = (data.kills or 0) + 1
    saveStats(license)
end

---@param source string
---@return PlayerStats
local function GetPlayerStats(source)
    local license = GetLicense(source)
    if not license then return { identifier = '', name = 'Unknown', kills = 0, deaths = 0 } end
    local data = getStats(license, GetPlayerName(source))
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
    iterateKvp = iterateKvp,
}
