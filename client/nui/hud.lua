-- TEMP: this is a Temporary implementation to test the Money System, will replaced with a proper #nui
local ClientConfig = require('client.config')

local RANK_BAR_COMPONENT <const> = 19 -- MP_RANK_BAR
local RANK_BAR_COLOUR <const> = 116 -- HUD_COLOUR_FREEMODE
local LOAD_TIMEOUT <const> = ClientConfig.Spawn.loadTimeout

---@type string?
local activeWallet

---@type number? last synced XP, nil until the first sync after joining
local lastXp

---@param money integer
local function UpdateMoneyDisplay(money)
    SetMultiplayerBankCash()

    StatSetInt('BANK_BALANCE', money or 0, true)
end

lib.onClient(lib.CLIENT_EVENT.WALLET_CHANGED, function(payload)
    activeWallet = payload.wallet

    if activeWallet then
        UpdateMoneyDisplay(payload.money)
    else
        RemoveMultiplayerBankCash()
    end
end)

lib.onClient(lib.CLIENT_EVENT.MONEY_UPDATED, function(payload)
    if payload.wallet ~= activeWallet then return end

    UpdateMoneyDisplay(payload.money)
end)

---@return boolean
local function awaitRankBar()
    RequestScaleformScriptHudMovie(RANK_BAR_COMPONENT)

    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT)
end

--- Shows the GTA rank bar filling from `previousXp` to the current XP inside the current level.
---@param progression ClientPayload.XpUpdated
---@param previousXp number
local function showRankBar(progression, previousXp)
    if not awaitRankBar() then return end

    local xp, level, levelXp, nextLevelXp in progression
    local levelStartXp = math.floor(xp - levelXp)

    BeginScaleformScriptHudMovieMethod(RANK_BAR_COMPONENT, 'SET_COLOUR')
    ScaleformMovieMethodAddParamInt(RANK_BAR_COLOUR)
    EndScaleformMovieMethod()

    BeginScaleformScriptHudMovieMethod(RANK_BAR_COMPONENT, 'SET_RANK_SCORES')
    ScaleformMovieMethodAddParamInt(levelStartXp)
    ScaleformMovieMethodAddParamInt(levelStartXp + math.floor(nextLevelXp))
    -- After a level up the bar starts empty at the new level.
    ScaleformMovieMethodAddParamInt(math.floor(math.max(previousXp, levelStartXp)))
    ScaleformMovieMethodAddParamInt(math.floor(xp))
    ScaleformMovieMethodAddParamInt(level)
    ScaleformMovieMethodAddParamInt(100)
    EndScaleformMovieMethod()
end

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    local previousXp = lastXp
    lastXp = payload.xp
    lib.cache.set('progression', payload)

    if previousXp and payload.xp > previousXp then
        showRankBar(payload, previousXp)
    end
end)
