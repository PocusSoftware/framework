local Config = require('core.config.shared')
local ensurePlatform = require('core.client.platform')
local ui = lib.ui
local ClientConfig = require('core.config.client')
local Clothing = require('core.shared.clothing')

local DEATH_RESPAWN_DELAY <const> = ClientConfig.Spawn.deathRespawnDelay
local LOAD_TIMEOUT <const> = ClientConfig.Spawn.loadTimeout
local FADE_DURATION <const> = ClientConfig.Spawn.fadeDuration
local COUNTDOWN_STEP <const> = ClientConfig.Spawn.countdownStep
local SPAWN_COORDS <const> = Config.Lobby.coords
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
    local ped = PlayerPedId()
    if ped ~= 0 and GetEntityModel(ped) == model then
        ClearPedBloodDamage(ped)
        ResetPedVisibleDamage(ped)
        return true
    end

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
    ---@type integer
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
        local hash = math.floor(joaat(loadout[i]))
        GiveWeaponToPed(playerPed, hash, 255, false, i == 1)
        SetPedInfiniteAmmo(playerPed, core.gamemode.option('infiniteAmmo') ~= false, hash)
    end
end

---@type ClientPayload.Spawn?
local pendingSpawn

---@return boolean
local function hasPendingSpawn()
    return pendingSpawn ~= nil
end

local function blockInput()
    DisableControlAction(0, 1, true)
    DisableControlAction(0, 2, true)
    DisableControlAction(0, 25, true)
    DisablePlayerFiring(lib.cache.playerId, true)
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

    while not pendingSpawn and not NetworkDoesEntityExistWithNetworkId(netId) and GetGameTimer() < timeout do
        Wait(50)
    end

    if pendingSpawn or not NetworkDoesEntityExistWithNetworkId(netId) then
        return
    end

    SetPedIntoVehicle(playerPed, NetToVeh(netId), -1)
end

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
---@type TickTask?
local countdownInput

---@type integer
---@diagnostic disable-next-line: assign-type-mismatch
local FEMALE_MODEL = `mp_f_freemode_01`
---@type integer
---@diagnostic disable-next-line: assign-type-mismatch
local MALE_MODEL = `mp_m_freemode_01`

---@return integer
local function savedModel()
    ---@type PlayerAppearance|AppearanceData|false
    local saved = Clothing.FetchSavedAppearance()
    if saved and saved.model == 'mp_f_freemode_01' then
        return FEMALE_MODEL
    end
    return MALE_MODEL
end

---@param name string?
---@return integer
local function resolveModel(name)
    if name == nil then
        return savedModel()
    end

    local model = math.floor(joaat(name))
    if not IsModelInCdimage(model) then
        print(('spawn: model %s does not exist, using the default'):format(name))
        return savedModel()
    end
    return model
end

---@type fun(opts: ClientPayload.Spawn)
local spawn

---@param opts ClientPayload.Spawn
local function runSpawn(opts)
    local coords, loadout, showCountdown, noCrits, vehicle in opts
    local model = resolveModel(opts.model)

    deathTime = nil
    lib.cache.set('spawned', false)

    awaitFadeOut()
    toggleFreeze(lib.cache.ped, true)
    if pendingSpawn then return end

    local floorReady = ensurePlatform(coords)
    if pendingSpawn then return end

    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()

    awaitSetPlayerModel(model)
    local playerPed = awaitPlayerPed(model)
    lib.cache.set('ped', playerPed)
    if pendingSpawn then return end

    awaitResurrect(playerPed, coords)
    if pendingSpawn then return end
    SetPedSuffersCriticalHits(playerPed, not noCrits)

    local health = opts.health or DEFAULT_HEALTH
    SetEntityMaxHealth(playerPed, health)
    SetEntityHealth(playerPed, health)
    SetPedArmour(playerPed, opts.armour or 0)

    local car = 0
    if vehicle then
        awaitSeat(playerPed, vehicle)
        if pendingSpawn then return end
        car = GetVehiclePedIsIn(playerPed, false)
        lib.cache.set('vehicle', car ~= 0 and car or nil)
        if car ~= 0 then
            FreezeEntityPosition(car, true)
            awaitCarOnGround(car, coords)
        end
    end

    RemoveAllPedWeapons(playerPed, false)
    if showCountdown then
        countdownInput = lib.tick.add(blockInput)
        SetGameplayCamRelativeHeading(0.0)
        SetGameplayCamRelativePitch(0.0, 1.0)
        awaitFadeIn()
        ui.countdown(3, COUNTDOWN_STEP, hasPendingSpawn)
        if pendingSpawn then return end
    end

    if loadout then
        giveLoadout(playerPed, loadout)
    end
    toggleFreeze(playerPed, false)
    if not showCountdown then awaitFadeIn() end

    if car ~= 0 then
        FreezeEntityPosition(car, false)
    end

    lib.cache.set('spawnInvincible', opts.invincible == true)
    SetPlayerInvincible(lib.cache.playerId, lib.cache.spawnInvincible)

    FreezeEntityPosition(playerPed, not floorReady or opts.frozen == true)
    SetPlayerControl(lib.cache.playerId, not opts.frozen, 0)
end

---@param opts ClientPayload.Spawn
function spawn(opts)
    if isSpawning then
        pendingSpawn = opts
        return
    end

    isSpawning = true
    local ok, err = xpcall(runSpawn, debug.traceback, opts)
    if countdownInput then
        countdownInput:stop()
        countdownInput = nil
    end
    isSpawning = false

    if not ok then
        CreateThread(function()
            error(err, 0)
        end)
    end

    local pending = pendingSpawn
    if pending then
        pendingSpawn = nil
        spawn(pending)
        return
    end

    if not ok then return end

    lib.emitServer(lib.SERVER_EVENT.PLAYER_SPAWNED, {})
    lib.cache.set('spawned', true)
end

RegisterCommand('die', function()
    SetEntityHealth(lib.cache.ped, 0)
end, false)

---@param event string
---@param data table
AddEventHandler('gameEventTriggered', function(event, data)
    ---@cast data integer[]
    if event ~= 'CEventNetworkEntityDamage' then return end

    local victim = data[1]
    local victimKilled = data[6]
    if deathTime ~= nil or victim ~= lib.cache.ped or victimKilled == nil then
        return
    end
    if not IsEntityDead(lib.cache.ped) then return end

    deathTime = GetGameTimer()
    lib.cache.set('spawned', false)
    if not core.gamemode.isFeatureAllowed('fallbackRespawn') then return end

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
end)
