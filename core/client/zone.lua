local ClientConfig = require('core.config.client')

local CHECKPOINT <const> = ClientConfig.Safezone
local GHOST_ALPHA <const> = 100

local inZone = false
---@type integer?
local checkpoint
---@type CPoint?
local checkpointPoint

---@param state boolean
local function enablePvP(state)
    local game = lib.cache.game
    local protectTeam = game ~= nil and game.teams ~= nil and not game.friendlyFire
    SetCanAttackFriendly(lib.cache.ped, state and not protectTeam, false)
    NetworkSetFriendlyFireOption(state)
    SetPlayerInvincible(lib.cache.playerId, not state or lib.cache.spawnInvincible == true)
end

local function deleteCheckpoint()
    if checkpoint then
        DeleteCheckpoint(checkpoint)
        checkpoint = nil
    end
end

---@param point CPoint
local function createCheckpoint(point)
    deleteCheckpoint()
    local coords, color = point.coords, CHECKPOINT.color
    checkpoint = CreateCheckpoint(CHECKPOINT.checkpointType, coords.x, coords.y, coords.z, coords.x, coords.y, coords.z, point.diameter, color.r, color.g, color.b, color.a, 0)
end

---@param safezone GameModeSafezone?
local function showCheckpoint(safezone)
    if checkpointPoint then
        checkpointPoint:remove()
        checkpointPoint = nil
    end
    deleteCheckpoint()
    if not safezone then return end

    checkpointPoint = lib.points.new({
        coords = safezone.coords,
        distance = safezone.radius + CHECKPOINT.drawDistance,
        diameter = safezone.radius * 2,
        onEnter = createCheckpoint,
        onExit = deleteCheckpoint,
    })
end

---@type GameModeSafezone?
local shownSafezone

local function enterLobby()
    inZone = false
    shownSafezone = nil
    showCheckpoint(nil)
    SetEntityAlpha(lib.cache.ped, 255, false)
    enablePvP(false)
    RemoveAllPedWeapons(lib.cache.ped, false)
end

lib.onCache('game', function(game)
    if game == nil then
        enterLobby()
        return
    end

    ---@type GameModeSafezone?
    local safezone = game.options?.safezone
    if safezone?.coords ~= shownSafezone?.coords or safezone?.radius ~= shownSafezone?.radius then
        shownSafezone = safezone
        showCheckpoint(safezone)
    end
    if not inZone then
        enablePvP(true)
    end
end)

lib.onCache('weapon', function(weapon)
    if lib.cache.game == nil and weapon and weapon ~= `WEAPON_UNARMED` then
        RemoveAllPedWeapons(lib.cache.ped, false)
    end
end)

lib.onCache('spawned', function(spawned)
    if not spawned then return end

    if lib.cache.game == nil then
        enterLobby()
        return
    end

    inZone = false
    ---@type GameModeSafezone?
    local safezone = core.gamemode.option('safezone')
    if safezone then
        inZone = #(GetEntityCoords(lib.cache.ped).xy - safezone.coords.xy) <= safezone.radius
    end

    SetEntityAlpha(lib.cache.ped, inZone and GHOST_ALPHA or 255, false)
    enablePvP(not inZone)
end)

lib.onClient(lib.CLIENT_EVENT.ZONE_ENTERED, function()
    if lib.cache.game == nil then return end
    inZone = true
    SetEntityAlpha(lib.cache.ped, GHOST_ALPHA, false)
    enablePvP(false)
end)

lib.onClient(lib.CLIENT_EVENT.ZONE_EXITED, function()
    if lib.cache.game == nil then return end
    inZone = false
    SetEntityAlpha(lib.cache.ped, 255, false)
    enablePvP(true)
end)

enterLobby()

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    showCheckpoint(nil)
end)
