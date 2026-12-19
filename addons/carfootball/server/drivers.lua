local config = require('addons.carfootball.config.shared')
local serverConfig = require('addons.carfootball.config.server')
local carfootball = require('addons.carfootball.shared.components')

local games = core.game
local ecsCore = lib.ecs.core

local SetVehicleCustomPrimaryColour = SetVehicleCustomPrimaryColour
local SetVehicleCustomSecondaryColour = SetVehicleCustomSecondaryColour
local SetVehicleNumberPlateText = SetVehicleNumberPlateText

local FIELD <const> = config.CarFootball
local SETTINGS <const> = serverConfig.CarFootball
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local FALL_HEIGHT <const> = FIELD.center.z - FIELD.fallDepth
local PICK_COOLDOWN <const> = 1000 ---@type integer

---@type EcsSystemSpec
local detectDriverFalls = {
    name = 'DetectDriverFalls',
    query = { with = { ecsCore.Player, carfootball.OnField, ecsCore.HasPed } },
    reads = { ecsCore.Position },
    emits = { carfootball.DriverFell },
    run = function(ctx)
        local positions = ctx.view(ecsCore.Position)
        local entities, count in ctx
        local slot, z in positions
        for i = 1, count do
            local driver = entities[i]
            local p = slot[driver]
            if p and z[p] < FALL_HEIGHT then
                ctx.emit(carfootball.DriverFell, driver)
            end
        end
    end,
}

---@type EcsSystemSpec
local putDriversOnField = {
    name = 'PutDriversOnField',
    phase = 'apply',
    receives = { ecsCore.PlayerSpawned },
    writes = { carfootball.OnField },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.PlayerSpawned)
        for i = 1, spawned.count do
            local driver = spawned.entity[i]
            if driver and not ctx.has(driver, carfootball.OnField) then
                ctx.add(driver, carfootball.OnField)
            end
        end
    end,
}

---@type EcsSystemSpec
local scheduleRespawns = {
    name = 'ScheduleRespawns',
    phase = 'apply',
    after = { 'PutDriversOnField' },
    receives = { carfootball.DriverFell, ecsCore.PlayerDied },
    writes = { carfootball.OnField },
    schedules = { carfootball.RespawnDue },
    resources = { read = { carfootball.Match } },
    run = function(ctx)
        local fell, died = ctx.received(carfootball.DriverFell), ctx.received(ecsCore.PlayerDied)

        if fell.count + died.count == 0 then return end
        local match = ctx.resource(carfootball.Match)
        if match.phase == carfootball.Phase.finished then return end
        ---@type table<EcsEntity, boolean>
        local scheduled = {}
        local function schedule(driver)
            if not driver or scheduled[driver] or not ctx.has(driver, carfootball.OnField) then return end
            scheduled[driver] = true
            ctx.remove(driver, carfootball.OnField)
            ctx.emitAfter(RESPAWN_DELAY, carfootball.RespawnDue, driver, match.kickoffId)
        end

        for i = 1, fell.count do
            schedule(fell.driver[i])
        end
        for i = 1, died.count do
            schedule(died.entity[i])
        end
    end,
}

---@type EcsSystemSpec
local respawnDrivers = {
    name = 'RespawnDrivers',
    phase = 'apply',
    after = { 'ScheduleRespawns' },
    receives = { carfootball.RespawnDue },
    reads = { ecsCore.Player },
    resources = { read = { ecsCore.Game, carfootball.Match } },
    run = function(ctx)
        local due = ctx.received(carfootball.RespawnDue)
        if due.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local match = ctx.resource(carfootball.Match)
        if match.phase == carfootball.Phase.finished then return end
        for i = 1, due.count do
            local driver = due.driver[i]
            local player = driver and ctx.read(driver, ecsCore.Player, 'serverId')
            if player and due.kickoffId[i] == match.kickoffId and not ctx.has(driver, carfootball.OnField) then
                games.respawn(gameId, player)
            end
        end
    end,
}

---@type EcsSystemSpec
local handleVehiclePicks = {
    name = 'HandleVehiclePicks',
    phase = 'apply',
    receives = { carfootball.VehiclePickRequested },
    resources = { read = { ecsCore.Game, carfootball.Match }, write = { carfootball.VehicleChoice } },
    run = function(ctx)
        local picks = ctx.received(carfootball.VehiclePickRequested)
        if picks.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        local choice = ctx.resource(carfootball.VehicleChoice)
        local gameId = ctx.resource(ecsCore.Game).id

        for i = 1, picks.count do
            local index = picks.index[i]
            local allowed = picks.driver[i] and match.phase == carfootball.Phase.waiting and FIELD.vehicles[index] ~= nil
            if allowed and index ~= choice.vehicleIndex and ctx.now - choice.pickedAt >= PICK_COOLDOWN then
                ctx.setResource(carfootball.VehicleChoice, 'vehicleIndex', index)
                choice.pickedAt = ctx.now

                for _, player in ipairs(games.getPlayers(gameId) or {}) do
                    games.replaceVehicle(gameId, player)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local paintVehicles = {
    name = 'PaintVehicles',
    phase = 'write',
    receives = { ecsCore.VehicleSpawned },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.VehicleSpawned)
        if spawned.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, spawned.count do
            local owner = spawned.owner[i]
            local team = owner ~= 0 and games.getFromPlayer(owner) == gameId and games.getTeam(owner)
            local teamConfig = team and FIELD.teams[team]
            if teamConfig then
                local vehicle = spawned.handle[i]
                local r, g, b = table.unpack(teamConfig.rgb)
                SetVehicleCustomPrimaryColour(vehicle, r, g, b)
                SetVehicleCustomSecondaryColour(vehicle, r, g, b)
                SetVehicleNumberPlateText(vehicle, lib.locale('carfootball.teams.' .. team):upper())
            end
        end
    end,
}

return {
    detectDriverFalls = detectDriverFalls,
    systems = { putDriversOnField, scheduleRespawns, respawnDrivers, handleVehiclePicks },
    paintVehicles = paintVehicles,
}
