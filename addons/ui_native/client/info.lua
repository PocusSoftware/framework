local ClientConfig = require('addons.ui_native.config.client')
local sounds = require('addons.ui_native.client.sounds')

local RANK_BAR_COMPONENT <const> = 19
local RANK_BAR_COLOUR <const> = 116
local RANK_BAR_LOSS_COLOUR <const> = 6
local LOAD_TIMEOUT <const> = ClientConfig.loadTimeout
local RANK_BAR_REFRESH <const> = 3000
local RANK_BAR_RETRY <const> = 250
local HUD_CASH <const> = 3
local HUD_MP_CASH <const> = 4
local HUD_CASH_CHANGE <const> = 13
local RANK_UP_FIRST_DELAY <const> = 1000
local RANK_UP_INTERVAL <const> = 1100

---@param level integer
---@return integer
local function levelFloor(level)
    return core.economy.levelFloor(level)
end

---@param level integer
---@param fromXp number
---@param toXp number
---@param colour integer
local function drawRankBar(level, fromXp, toXp, colour)
    BeginScaleformScriptHudMovieMethod(RANK_BAR_COMPONENT, 'SET_COLOUR')
    ScaleformMovieMethodAddParamInt(colour)
    EndScaleformMovieMethod()

    BeginScaleformScriptHudMovieMethod(RANK_BAR_COMPONENT, 'SET_RANK_SCORES')
    ScaleformMovieMethodAddParamInt(levelFloor(level))
    ScaleformMovieMethodAddParamInt(levelFloor(level + 1))
    ScaleformMovieMethodAddParamInt(math.floor(fromXp))
    ScaleformMovieMethodAddParamInt(math.floor(toXp))
    ScaleformMovieMethodAddParamInt(level)
    ScaleformMovieMethodAddParamInt(100)
    EndScaleformMovieMethod()
end

---@param levelsUp integer
local function playRankUps(levelsUp)
    lib.tick.add(function()
        sounds.play('rankUp')
        levelsUp -= 1
        if levelsUp == 0 then return false end
    end, RANK_UP_INTERVAL, nil, RANK_UP_FIRST_DELAY)
end

---@param previous ClientPayload.XpUpdated
---@param current ClientPayload.XpUpdated
local function drawRankChange(previous, current)
    if current.xp < previous.xp then
        local level = current.level
        drawRankBar(level, math.min(previous.xp, levelFloor(level + 1)), current.xp, RANK_BAR_LOSS_COLOUR)
        return
    end

    local fromXp = previous.xp
    for level = previous.level, current.level - 1 do
        drawRankBar(level, fromXp, levelFloor(level + 1), RANK_BAR_COLOUR)
        fromXp = levelFloor(level + 1)
    end

    drawRankBar(current.level, fromXp, current.xp, RANK_BAR_COLOUR)
end

---@param previous ClientPayload.XpUpdated
---@param current ClientPayload.XpUpdated
local function showRankChange(previous, current)
    local levelsUp = current.level - previous.level
    if levelsUp > 0 then
        playRankUps(levelsUp)
    end

    if HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) then
        drawRankChange(previous, current)
        return
    end

    RequestScaleformScriptHudMovie(RANK_BAR_COMPONENT)
    local giveUpAt = GetGameTimer() + LOAD_TIMEOUT
    lib.tick.add(function(now)
        if HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) then
            drawRankChange(previous, current)
            return false
        end
        if now >= giveUpAt then return false end
    end)
end

---@type ClientPayload.XpUpdated?
local synced

lib.onCache('progression', function(payload, previous)
    synced = payload
    if previous and payload and payload.xp ~= previous.xp then
        showRankChange(previous, payload)
    end
end)

---@type TickTask?
local infoTask
local nextRankBar = 0
local cashVisible = false

local function hideCash()
    cashVisible = false
    DisplayCash(false)
    RemoveMultiplayerBankCash()
    RemoveMultiplayerWalletCash()
    HideHudComponentThisFrame(HUD_CASH)
    HideHudComponentThisFrame(HUD_MP_CASH)
    HideHudComponentThisFrame(HUD_CASH_CHANGE)
end

local function updateCash()
    local wallet = lib.cache.wallet
    if not wallet?.wallet then
        hideCash()
        return
    end

    cashVisible = true
    StatSetInt('BANK_BALANCE', math.floor(wallet.money or 0), true)
    DisplayCash(true)
    SetMultiplayerBankCash()
end

---@param now integer
local function drawInfo(now)
    if cashVisible then
        ShowHudComponentThisFrame(HUD_CASH)
        ShowHudComponentThisFrame(HUD_MP_CASH)
    end

    if synced and now >= nextRankBar then
        if HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) then
            nextRankBar = now + RANK_BAR_REFRESH
            drawRankBar(synced.level, synced.xp, synced.xp, RANK_BAR_COLOUR)
        else
            nextRankBar = now + RANK_BAR_RETRY
            RequestScaleformScriptHudMovie(RANK_BAR_COMPONENT)
        end
    end
end

hideCash()

lib.onCache('wallet', function()
    if lib.cache.infoHeld then updateCash() end
end)

lib.onCache('infoHeld', function(held)
    lib.cache.set('hudInfo', held)
    if held then
        nextRankBar = 0
        updateCash()
        infoTask = lib.tick.add(drawInfo)
    else
        if infoTask then infoTask:stop() end
        infoTask = nil
        hideCash()
        RemoveScaleformScriptHudMovie(RANK_BAR_COMPONENT)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    if cashVisible then RemoveMultiplayerBankCash() end
    DisplayCash(true)
end)
