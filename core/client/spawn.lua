local Config = require('core.shared.config')
local ui = lib.ui
local ClientConfig = require('core.client.config')

local DEATH_RESPAWN_DELAY <const> = ClientConfig.Spawn.deathRespawnDelay
local LOAD_TIMEOUT <const> = ClientConfig.Spawn.loadTimeout
local FADE_DURATION <const> = ClientConfig.Spawn.fadeDuration
local COUNTDOWN_STEP <const> = ClientConfig.Spawn.countdownStep
local SPAWN_COORDS <const> = Config.Lobby.coords
--TEMP: make this static to be either male or female model, no config. hmmm maybe a skinmenu rework.
local SPAWN_MODEL <const> = ClientConfig.Spawn.model
local DEFAULT_HEALTH <const> = 200

---@param ped integer
---@param shouldFreeze boolean
local function toggleFreeze(ped, shouldFreeze)
    local playerId = lib.cache.playerId

    SetPlayerControl(playerId, not shouldFreeze, 1)
    SetEntityVisible(ped, not shouldFreeze, false)
    SetEntityAlpha(ped, shouldFreeze and 0 or 255, false)
    SetEntityCollision(ped, not shouldFreeze, not shouldFreeze)
    FreezeEntityPosition(ped, shouldFreeze)
    SetPlayerInvincible(playerId, shouldFreeze)

    if shouldFreeze then
        ClearPedTasksImmediately(ped)
    end
end

---@param model integer
---@return boolean
local function awaitSetPlayerModel(model)
    RequestModel(model)
    local timeout = GetGameTimer() + LOAD_TIMEOUT

    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not HasModelLoaded(model) then
        return false
    end

    SetPlayerModel(lib.cache.playerId, model)
    SetModelAsNoLongerNeeded(model)

    return true
end

---@param model integer
---@return integer
local function awaitPlayerPed(model)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    local ped

    repeat
        ped = PlayerPedId()
        if ped ~= 0 and DoesEntityExist(ped) and GetEntityModel(ped) == model then
            return ped
        end

        Wait(50)
    until GetGameTimer() >= timeout

    return ped
end

local function awaitFadeOut()
    if IsScreenFadingOut() or IsScreenFadedOut() then
        return
    end
    DoScreenFadeOut(FADE_DURATION)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not IsScreenFadedOut() and GetGameTimer() < timeout do
        Wait(50)
    end
end

local function awaitFadeIn()
    if IsScreenFadingIn() or IsScreenFadedIn() then
        return
    end
    DoScreenFadeIn(FADE_DURATION)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not IsScreenFadedIn() and GetGameTimer() < timeout do
        Wait(50)
    end
end

---@param playerPed integer
---@param loadout string[]
local function giveLoadout(playerPed, loadout)
    lib.cache.set('loadout', loadout)
    RemoveAllPedWeapons(playerPed, false)
    for i = 1, #loadout do
        GiveWeaponToPed(playerPed, math.floor(joaat(loadout[i])), 255, false, i == 1)
    end
end

local function playRoundCountdown()
    local scaleform = RequestScaleformMovie('COUNTDOWN')
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformMovieLoaded(scaleform) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not HasScaleformMovieLoaded(scaleform) then
        return
    end

    for i = 3, 1, -1 do
        PushScaleformMovieFunction(scaleform, 'SET_MESSAGE')
        PushScaleformMovieFunctionParameterInt(i)
        PopScaleformMovieFunctionVoid()
        ui.sound('countdown')

        local stepEnd = GetGameTimer() + COUNTDOWN_STEP
        while GetGameTimer() < stepEnd do
            DrawScaleformMovieFullscreen(scaleform, 255, 255, 255, 255, 0)
            Wait(0)
        end
    end

    SetScaleformMovieAsNoLongerNeeded(scaleform)
    ui.sound('go')
end

---@param playerPed integer
---@param coords vector3 | vector4
local function awaitResurrect(playerPed, coords)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.w or 0.0, 100, false)
    ClearPedTasksImmediately(playerPed)
    SetPedDefaultComponentVariation(playerPed)

    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasCollisionLoadedAroundEntity(playerPed) and GetGameTimer() < timeout do
        Wait(50)
    end
end

---@param playerPed integer
---@param netId integer
local function awaitSeat(playerPed, netId)
    local timeout = GetGameTimer() + LOAD_TIMEOUT

    while not NetworkDoesEntityExistWithNetworkId(netId) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not NetworkDoesEntityExistWithNetworkId(netId) then
        return
    end

    SetPedIntoVehicle(playerPed, NetToVeh(netId), -1)
end

--- The car came in before the ground around it streamed in and may have sunk into it or
--- below, put it back on the spawn point once the collision is there.
---@param car integer
---@param coords vector3 | vector4
local function awaitCarOnGround(car, coords)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)

    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasCollisionLoadedAroundEntity(car) and GetGameTimer() < timeout do
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        Wait(50)
    end

    SetEntityCoordsNoOffset(car, coords.x, coords.y, coords.z + 0.5, false, false, false)
    SetEntityHeading(car, coords.w or 0.0)
    SetVehicleOnGroundProperly(car)
end

local deathTime = nil
local isSpawning = false
---@type ClientPayload.Spawn? the newest spawn that came in during another, run right after it
local pendingSpawn

--- The model to spawn as: the mode's, if the game has it, otherwise the freemode ped.
---@param name string?
---@return integer
local function resolveModel(name)
    if name == nil then
        return SPAWN_MODEL --[[@as integer]]
    end

    local model = math.floor(joaat(name))
    if not IsModelInCdimage(model) then
        print(('spawn: model %s does not exist, using the default'):format(name))
        return SPAWN_MODEL --[[@as integer]]
    end
    return model
end

local spawn

---@param opts ClientPayload.Spawn
function spawn(opts)
    if isSpawning then
        pendingSpawn = opts
        return
    end

    local coords, loadout, showCountdown, noCrits, vehicle in opts
    local model = resolveModel(opts.model)

    isSpawning = true
    deathTime = nil
    -- Every spawn resets the clothes, listeners must see it even when the player was alive.
    lib.cache.set('spawned', false)

    awaitFadeOut()
    toggleFreeze(PlayerPedId(), true)

    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()

    awaitSetPlayerModel(model)
    local playerPed = awaitPlayerPed(model)

    awaitResurrect(playerPed, coords)
    SetPedSuffersCriticalHits(playerPed, not noCrits)

    local health = opts.health or DEFAULT_HEALTH
    SetEntityMaxHealth(playerPed, health)
    SetEntityHealth(playerPed, health)
    SetPedArmour(playerPed, opts.armour or 0)

    -- The car stays put until the countdown is over, like the player.
    local car = 0
    if vehicle then
        awaitSeat(playerPed, vehicle)
        car = GetVehiclePedIsIn(playerPed, false)
        if car ~= 0 then
            FreezeEntityPosition(car, true)
            awaitCarOnGround(car, coords)
        end
    end

    RemoveAllPedWeapons(playerPed, false)
    if loadout then
        giveLoadout(playerPed, loadout)
    end

    if showCountdown then
        awaitFadeIn()
        playRoundCountdown()
        toggleFreeze(playerPed, false)
    else
        toggleFreeze(playerPed, false)
        awaitFadeIn()
    end

    if car ~= 0 then
        FreezeEntityPosition(car, false)
    end

    -- After unfreezing, which always clears these.
    if opts.invincible then
        SetPlayerInvincible(lib.cache.playerId, true)
    end
    if opts.frozen then
        FreezeEntityPosition(playerPed, true)
        SetPlayerControl(lib.cache.playerId, false, 0)
    end

    isSpawning = false

    local pending = pendingSpawn
    if pending then
        pendingSpawn = nil
        spawn(pending)
        return
    end

    lib.emitServer(lib.SERVER_EVENT.PLAYER_SPAWNED, {})
    lib.cache.set('spawned', true)
end

RegisterCommand('die', function()
    SetEntityHealth(lib.cache.ped, 0)
end, false)

---@param event string
---@param data table
AddEventHandler('gameEventTriggered', function(event, data)
    if event ~= 'CEventNetworkEntityDamage' then return end

    local victim = data[1]
    local victimKilled = data[6]
    if deathTime ~= nil or victim ~= lib.cache.ped or victimKilled == nil then
        return
    end
    if not IsEntityDead(lib.cache.ped) then return end

    deathTime = GetGameTimer()
    lib.cache.set('spawned', false)

    SetTimeout(DEATH_RESPAWN_DELAY, function()
        if not deathTime then return end
        spawn({ coords = SPAWN_COORDS })
    end)
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do
        Wait(500)
    end

    OnesyncEnableRemoteAttachmentSanitization(true)
    spawn({ coords = SPAWN_COORDS })
end)

lib.onClient(lib.CLIENT_EVENT.SPAWN, spawn)

lib.onClient(lib.CLIENT_EVENT.VEHICLE_REPLACED, function(payload)
    awaitSeat(lib.cache.ped, payload.vehicle)
end)

lib.onClient(lib.CLIENT_EVENT.LOADOUT_SET, function(payload)
    giveLoadout(lib.cache.ped, payload.loadout)
    ui.sound('upgrade')
end)
