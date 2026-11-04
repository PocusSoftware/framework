
local ClientConfig = require('addons.ui_native.config.client')
local scoreboard = require('addons.ui_native.client.scoreboard')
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
local CASH_FADE_TIME <const> = 1000
local RANK_UP_FIRST_DELAY <const> = 1500
local RANK_UP_INTERVAL <const> = 1500

---@type string?
local activeWallet
---@type integer
local balance = 0

lib.onCache('wallet', function(wallet)
    activeWallet = wallet?.wallet
    balance = math.floor(wallet?.money or 0)
end)


---@return boolean
local function awaitRankBar()
    if HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) then return true end

    RequestScaleformScriptHudMovie(RANK_BAR_COMPONENT)

    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT)
end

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

---@param previous ClientPayload.XpUpdated
---@param current ClientPayload.XpUpdated
local function showRankChange(previous, current)
    local levelsUp = current.level - previous.level
    if levelsUp > 0 then
        CreateThread(function()
            for i = 1, levelsUp do
                Wait(i == 1 and RANK_UP_FIRST_DELAY or RANK_UP_INTERVAL)
                sounds.play('rankUp')
            end
        end)
    end

    if not awaitRankBar() then return end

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

---@type ClientPayload.XpUpdated? last synced progression, nil until the first sync after joining
local synced

lib.onCache('progression', function(payload, previous)
    synced = payload
    if previous and payload and payload.xp ~= previous.xp then
        CreateThread(function()
            showRankChange(previous, payload)
        end)
    end
end)

local infoHeld = false

local function showInfo()
    lib.cache.set('hudInfo', true)
    if activeWallet then
        StatSetInt('BANK_BALANCE', balance, true)
        SetMultiplayerBankCash()
    end

    CreateThread(function()
        scoreboard.refresh()
    end)

    local nextRankBar = 0
    while infoHeld do
        if activeWallet then
            ShowHudComponentThisFrame(HUD_CASH)
            ShowHudComponentThisFrame(HUD_MP_CASH)
        end

        if synced and GetGameTimer() >= nextRankBar then
            if HasScaleformScriptHudMovieLoaded(RANK_BAR_COMPONENT) then
                nextRankBar = GetGameTimer() + RANK_BAR_REFRESH
                drawRankBar(synced.level, synced.xp, synced.xp, RANK_BAR_COLOUR)
            else
                nextRankBar = GetGameTimer() + RANK_BAR_RETRY
                RequestScaleformScriptHudMovie(RANK_BAR_COMPONENT)
            end
        end

        scoreboard.draw()
        Wait(0)
    end

    lib.cache.set('hudInfo', false)
    RemoveScaleformScriptHudMovie(RANK_BAR_COMPONENT)
    RemoveMultiplayerBankCash()
    scoreboard.releaseHeadshots()

    local fadeEndsAt = GetGameTimer() + CASH_FADE_TIME
    while GetGameTimer() < fadeEndsAt and not infoHeld do
        HideHudComponentThisFrame(HUD_CASH)
        HideHudComponentThisFrame(HUD_MP_CASH)
        HideHudComponentThisFrame(HUD_CASH_CHANGE)
        Wait(0)
    end
end


lib.addKeybind({
    name = 'hud_info',
    description = lib.locale('keybinds.hud_info'),
    defaultKey = 'Z',
    onPressed = function()
        if infoHeld then return end
        infoHeld = true
        sounds.play('scoreboard')
        CreateThread(showInfo)
    end,
    onReleased = function()
        infoHeld = false
    end,
})
