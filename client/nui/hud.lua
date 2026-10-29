-- TEMP: this is a Temporary implementation to test the Money System, will replaced with a proper #nui
local ClientConfig = require('client.config')
local progression = require('shared.progression')
local scoreboard = require('client.ui.scoreboard')
local sounds = require('client.ui.sounds')

local RANK_BAR_COMPONENT <const> = 19 -- MP_RANK_BAR
local RANK_BAR_COLOUR <const> = 116 -- HUD_COLOUR_FREEMODE
local RANK_BAR_LOSS_COLOUR <const> = 6 -- HUD_COLOUR_RED
local LOAD_TIMEOUT <const> = ClientConfig.Spawn.loadTimeout
local RANK_BAR_REFRESH <const> = 3000 -- the rank bar hides itself, it is shown again while Z is held
local HUD_CASH <const> = 3
local HUD_MP_CASH <const> = 4
local HUD_CASH_CHANGE <const> = 13
local IDLE_WAIT <const> = 500

---@type string?
local activeWallet

--- Only stores the balance, the money is shown while Z is held.
---@param money integer
local function UpdateMoneyDisplay(money)
    StatSetInt('BANK_BALANCE', money or 0, true)
end

lib.onClient(lib.CLIENT_EVENT.WALLET_CHANGED, function(payload)
    activeWallet = payload.wallet

    if activeWallet then
        UpdateMoneyDisplay(payload.money)
    end
end)

lib.onClient(lib.CLIENT_EVENT.MONEY_UPDATED, function(payload)
    if payload.wallet ~= activeWallet then return end

    UpdateMoneyDisplay(payload.money)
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

local levelFloor = progression.levelFloor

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

    if current.level > previous.level then
        sounds.play('rankUp')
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

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    local previous = synced
    synced = payload
    lib.cache.set('progression', payload)

    if previous and payload.xp ~= previous.xp then
        showRankChange(previous, payload)
    end
end)

local infoHeld = false

--- Money, rank bar, player card and overhead ids while Z is held, like in GTA Online.
local function showInfo()
    lib.cache.set('hudInfo', true)
    if activeWallet then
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

        if synced and GetGameTimer() >= nextRankBar and awaitRankBar() then
            nextRankBar = GetGameTimer() + RANK_BAR_REFRESH
            drawRankBar(synced.level, synced.xp, synced.xp, RANK_BAR_COLOUR)
        end

        scoreboard.draw()
        Wait(0)
    end

    scoreboard.releaseHeadshots()
    RemoveMultiplayerBankCash()
    lib.cache.set('hudInfo', false)
end

-- GTA shows the money by itself whenever the balance changes, here it only shows on Z.
CreateThread(function()
    while true do
        if activeWallet == nil or infoHeld then
            Wait(IDLE_WAIT)
        else
            HideHudComponentThisFrame(HUD_CASH)
            HideHudComponentThisFrame(HUD_MP_CASH)
            HideHudComponentThisFrame(HUD_CASH_CHANGE)
            Wait(0)
        end
    end
end)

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
