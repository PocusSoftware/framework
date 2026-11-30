local config = require('addons.carfootball.config.shared')
local field = require('addons.carfootball.shared.field')
local carfootball = require('addons.carfootball.shared.components')
local client = require('addons.carfootball.client.components')
local ball = require('addons.carfootball.client.ball')
local aerial = require('addons.carfootball.client.aerial')

local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

local FIELD <const> = config.CarFootball
local TEAMS <const> = FIELD.teams
local BOOST <const> = FIELD.boost
local DROP_POINT <const> = field.toWorld(0.0, 0.0, 2.0)
local SHARD_DURATION <const> = 4000

---@param team string
---@return string
local function getTeamLabel(team)
    return TEAMS[team] and lib.locale('carfootball.teams.' .. team) or team
end

---@type EcsSystemSpec
local trackDriver = {
    name = 'TrackDriver',
    phase = 'read',
    query = { with = { ecsCore.Player }, added = { ecsCore.Player } },
    reads = { ecsCore.Player },
    writes = { client.MyDriver },
    run = function(ctx)
        local players = ctx.view(ecsCore.Player)
        for i = 1, ctx.count do
            local driver = ctx.entities[i]
            if players.serverId[players.slot[driver]] == lib.cache.serverId then
                ctx.add(driver, client.MyDriver)
            end
        end
    end,
}

---@type EcsSystemSpec
local announceBall = {
    name = 'AnnounceBall',
    query = { with = { carfootball.Ball }, added = { carfootball.Ball } },
    run = function(ctx)
        if ctx.count == 0 then return end

        if not IsModelInCdimage(ball.HASH) then
            print(('carfootball: ball model %s does not exist, change CarFootball.ball'):format(FIELD.ball))
        end
        lib.sounds.play('kickoff')
        ui.effect('appear', DROP_POINT)
    end,
}

---@type EcsSystemSpec
local announceOvertime = {
    name = 'AnnounceOvertime',
    resources = { read = { carfootball.Match }, write = { client.LocalDriver } },
    run = function(ctx)
        local driver = ctx.resource(client.LocalDriver)
        if driver.sawOvertime or ctx.resource(carfootball.Match).phase ~= carfootball.Phase.overtime then return end

        driver.sawOvertime = true
        lib.sounds.play('periodOver')
        ui.midsized(lib.locale('carfootball.overtime_title'), lib.locale('carfootball.overtime'), hud.HUD_COLOURS.red, SHARD_DURATION)
    end,
}

---@type EcsSystemSpec
local celebrateGoals = {
    name = 'CelebrateGoals',
    phase = 'apply',
    receives = { client.GoalAnnounced },
    run = function(ctx)
        local goals = ctx.received(client.GoalAnnounced)
        for i = 1, goals.count do
            local team, coords = goals.team[i], goals.coords[i]
            local key = team == lib.cache.gameTeam and 'carfootball.goal_own' or 'carfootball.goal_other'

            lib.sounds.play('goal')
            lib.sounds.play('ballPop')
            ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.4)
            ui.effect('goal', coords)
            ui.effect('confetti', coords, TEAMS[team]?.rgb)
            ui.midsized(lib.locale('carfootball.goal_title'), lib.locale(key, getTeamLabel(team)), TEAMS[team]?.hudColour or hud.HUD_COLOURS.white, SHARD_DURATION)
        end
    end,
}

---@type EcsSystemSpec
local refillBoost = {
    name = 'RefillBoost',
    phase = 'apply',
    receives = { client.DriverSpawned },
    resources = { write = { client.LocalDriver } },
    run = function(ctx)
        if ctx.received(client.DriverSpawned).count == 0 then return end

        local driver = ctx.resource(client.LocalDriver)
        driver.boost, driver.boostCooldownUntil = BOOST.max, 0
        aerial.clearDoubleJump()
    end,
}

return {
    trackDriver = trackDriver,
    announceBall = announceBall,
    announceOvertime = announceOvertime,
    celebrateGoals = celebrateGoals,
    refillBoost = refillBoost,
}
