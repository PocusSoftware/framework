local config = require('addons.economy.config.shared')
local stats = require('addons.economy.server.database.stats')

local getLicense = core.db.getLicense

local BASE_XP <const> = config.Progression.baseXp
local STEP_XP <const> = config.Progression.stepXp

---@class LevelInfo
---@field level integer
---@field levelXp number XP earned inside the current level
---@field nextLevelXp integer XP the current level needs to reach the next one

---@param xp number
---@return LevelInfo
local function getLevel(xp)
    local level = 1
    local needed = BASE_XP

    while xp >= needed do
        xp -= needed
        level += 1
        needed = BASE_XP + (level - 1) * STEP_XP
    end

    return { level = level, levelXp = xp, nextLevelXp = needed }
end

---@param src integer
---@param xp number
local function syncClientXP(src, xp)
    local info = getLevel(xp)
    lib.emitClient(src, lib.CLIENT_EVENT.XP_UPDATED, {
        xp = xp,
        level = info.level,
        levelXp = info.levelXp,
        nextLevelXp = info.nextLevelXp,
    })
end

---@param source integer
---@return table? data, string? license
local function getRecord(source)
    local license = getLicense(source)
    if not license then return end

    return stats.getStats(license), license
end

---@param source integer
---@return number
local function getPlayerXP(source)
    local data = getRecord(source)
    return data and data.xp or 0
end

---@param source integer
---@param amount number
---@return boolean
local function setPlayerXP(source, amount)
    local data, license = getRecord(source)
    if not data or not license then return false end

    data.xp = amount
    stats.saveStats(license)
    syncClientXP(source, amount)
    return true
end

---@param source integer
---@param amount number
---@return boolean
local function addPlayerXP(source, amount)
    return setPlayerXP(source, getPlayerXP(source) + math.floor(amount))
end

---@param source integer
---@param amount number
---@return boolean
local function removePlayerXP(source, amount)
    local current = getPlayerXP(source)
    if current < amount then return false end

    return setPlayerXP(source, current - amount)
end

---@param source integer
local function syncPlayerXP(source)
    syncClientXP(source, getPlayerXP(source))
end

return {
    GetLevel = getLevel,
    GetPlayerXP = getPlayerXP,
    AddPlayerXP = addPlayerXP,
    RemovePlayerXP = removePlayerXP,
    SetPlayerXP = setPlayerXP,
    SyncPlayerXP = syncPlayerXP,
}
