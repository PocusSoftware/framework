-- TEMP: this is a Temporary implementation to test the Money System, will replaced with a proper #nui
local ClientConfig = require('client.config')
local Config = require('shared.config')

local RANK_BAR_COMPONENT <const> = 19 -- MP_RANK_BAR
local RANK_BAR_COLOUR <const> = 116 -- HUD_COLOUR_FREEMODE
local RANK_BAR_LOSS_COLOUR <const> = 6 -- HUD_COLOUR_RED
local LOAD_TIMEOUT <const> = ClientConfig.Spawn.loadTimeout
local MONEY_DISPLAY_DURATION <const> = ClientConfig.Hud.moneyDisplayDuration
local HUD_CASH <const> = 3
local HUD_MP_CASH <const> = 4
local BASE_XP <const> = Config.Progression.baseXp
local STEP_XP <const> = Config.Progression.stepXp

---@type string?
local activeWallet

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

---@type integer
local moneyDisplayUntil = 0

--- Keeps the money HUD on screen for `MONEY_DISPLAY_DURATION`, like holding Z in GTA Online.
local function showMoney()
    if not activeWallet then return end

    local running = moneyDisplayUntil > GetGameTimer()
    moneyDisplayUntil = GetGameTimer() + MONEY_DISPLAY_DURATION
    SetMultiplayerBankCash()
    if running then return end

    CreateThread(function()
        while moneyDisplayUntil > GetGameTimer() do
            ShowHudComponentThisFrame(HUD_CASH)
            ShowHudComponentThisFrame(HUD_MP_CASH)
            Wait(0)
        end
    end)
end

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

--- Total XP needed to reach `level`.
---@param level integer
---@return integer
local function levelFloor(level)
    local n = level - 1
    return n * BASE_XP + STEP_XP * n * (n - 1) // 2
end

--- Queues one rank bar for `level`, filling from `fromXp` to `toXp` (total XP).
--- Bars queued back to back play one after another.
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

--- Animates the bar from `previous` to `current`, one bar per level crossed.
---@param previous ClientPayload.XpUpdated
---@param current ClientPayload.XpUpdated
local function showRankChange(previous, current)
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
local progression

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    local previous = progression
    progression = payload
    lib.cache.set('progression', payload)

    if previous and payload.xp ~= previous.xp then
        showRankChange(previous, payload)
    end
end)

lib.addKeybind({
    name = 'hud_info',
    description = lib.locale('keybinds.hud_info'),
    defaultKey = 'Z',
    onPressed = function()
        showMoney()

        if progression and awaitRankBar() then
            drawRankBar(progression.level, progression.xp, progression.xp, RANK_BAR_COLOUR)
        end
    end,
})
