local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')
local client = require('addons.tron.client.components')
local trailMath = require('addons.tron.shared.trails')
local trails = require('addons.tron.client.trails')

local core = lib.ecs.core
local ui = lib.ui

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local SHARD_DURATION <const> = 4000

---@param color integer
---@return GameOutfit
local function outfitFor(color)
    local outfit = table.clone(GetEntityModel(lib.cache.ped) == `mp_f_freemode_01` and TRON.outfit.female or TRON.outfit.male)
    local texture = COLORS[color].texture

    for kind, slots in pairs(TRON.outfitColored) do
        local variations = table.clone(outfit[kind])
        outfit[kind] = variations
        for _, slot in ipairs(slots) do
            variations[slot] = table.clone(variations[slot])
            variations[slot].texture = texture
        end
    end
    return outfit
end

---@type EcsSystemSpec
local trackRiders = {
    name = 'TrackRiders',
    phase = 'read',
    query = { with = { tron.Rider, core.Player }, added = { tron.Rider } },
    reads = { tron.Rider, core.Player },
    writes = { tron.TrailBuilder, client.LastSeen, client.MyRider },
    resources = { write = { client.LocalPlayer } },
    run = function(ctx)
        if ctx.count == 0 then return end

        local riders, players = ctx.view(tron.Rider) --[[@as TronRiderStore]], ctx.view(core.Player)
        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local slot = riders.slot[rider]
            ctx.add(rider, tron.TrailBuilder)
            ctx.add(rider, client.LastSeen, { lives = riders.lives[slot], color = riders.color[slot] })
            if players.serverId[players.slot[rider]] == lib.cache.serverId then
                ctx.add(rider, client.MyRider)
            end
        end
        ctx.resource(client.LocalPlayer).hudDirty = true
    end,
}

---@type EcsSystemSpec
local reactToRiderChanges = {
    name = 'ReactToRiderChanges',
    query = { with = { tron.Rider, client.LastSeen }, changed = { tron.Rider } },
    reads = { tron.Rider },
    writes = { client.LastSeen },
    resources = { read = { tron.MatchClock }, write = { client.LocalPlayer } },
    run = function(ctx)
        if ctx.count == 0 then return end

        local riders = ctx.view(tron.Rider) --[[@as TronRiderStore]]
        local seen = ctx.view(client.LastSeen) --[[@as TronLastSeenStore]]
        local localPlayer = ctx.resource(client.LocalPlayer)
        local running = tron.inPlay(ctx.resource(tron.MatchClock).phase)
        local crashed = false

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local slot, seenSlot = riders.slot[rider], seen.slot[rider]
            local lives, before = riders.lives[slot], seen.lives[seenSlot]
            if lives < before then
                crashed = true
                if lives == 0 and running and ctx.has(rider, client.MyRider) then
                    ui.shard(lib.locale('tron.out_title'), lib.locale('tron.out'), SHARD_DURATION)
                end
            end
            seen.lives[seenSlot], seen.color[seenSlot] = lives, riders.color[slot]

            if ctx.has(rider, client.MyRider) and riders.color[slot] ~= localPlayer.outfitColor then
                localPlayer.outfitColor = riders.color[slot]
                lib.cache.set('outfit', outfitFor(riders.color[slot]))
            end
        end

        if crashed and running then
            lib.sounds.play('crash')
        end
        localPlayer.hudDirty = true
    end,
}

---@type EcsSystemSpec
local protectFreshRiders = {
    name = 'ProtectFreshRiders',
    query = { with = { tron.Rider }, added = { tron.OnBike } },
    writes = { tron.Protected },
    run = function(ctx)
        for i = 1, ctx.count do
            ctx.add(ctx.entities[i], tron.Protected, { endsAt = ctx.now + RESPAWN_GRACE })
        end
    end,
}

---@param ctx EcsContext
---@param rider EcsEntity
---@param rgb integer[]?
local function releaseTrail(ctx, rider, rgb)
    local builders = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
    local segments = ctx.view(tron.TrailSegment) --[[@as TronTrailSegmentStore]]
    local slot = builders.slot[rider]
    if slot == nil then return end
    local oldest = trailMath.oldestPoint(builders.pointIndex[slot])

    local children = ctx.children(rider)
    for i = 1, #children do
        local segment = children[i]
        local s = segments.slot[segment]
        if s then
            if rgb then
                ctx.remove(segment, core.ChildOf)
                ctx.add(segment, tron.Vanishing, {
                    vanishStartedAt = ctx.now,
                    startOpacity = trails.tailFade(segments.pointIndex[s] - oldest),
                    r = rgb[1],
                    g = rgb[2],
                    b = rgb[3],
                })
            else
                ctx.destroy(segment)
            end
        end
    end

    builders.pointIndex[slot] = 0
    builders.hasLastPoint[slot] = false
end

---@type EcsSystemSpec
local releaseTrails = {
    name = 'ReleaseTrails',
    query = { with = { tron.Rider, tron.TrailBuilder }, removed = { tron.OnBike } },
    reads = { tron.Rider, tron.TrailSegment },
    writes = { tron.TrailBuilder, tron.Vanishing, core.ChildOf },
    resources = { read = { tron.MatchClock } },
    run = function(ctx)
        local running = tron.inPlay(ctx.resource(tron.MatchClock).phase)
        local riders = ctx.view(tron.Rider) --[[@as TronRiderStore]]
        local builders = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            if ctx.alive(rider) and riders.slot[rider] then
                local color = running and builders.pointIndex[builders.slot[rider]] > 1 and COLORS[riders.color[riders.slot[rider]]]
                releaseTrail(ctx, rider, color and color.rgb or nil)
            end
        end

        if not running then
            for i = 1, builders.count do
                if builders.pointIndex[i] > 0 then
                    releaseTrail(ctx, builders.entity[i], nil)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local announceSuddenDeath = {
    name = 'AnnounceSuddenDeath',
    resources = { read = { tron.MatchClock }, write = { client.LocalPlayer } },
    run = function(ctx)
        local localPlayer = ctx.resource(client.LocalPlayer)
        if localPlayer.sawSuddenDeath or ctx.resource(tron.MatchClock).phase ~= tron.Phase.suddenDeath then return end

        localPlayer.sawSuddenDeath = true
        lib.sounds.play('flash')
        ui.shard(lib.locale('tron.sudden_death_title'), lib.locale('tron.sudden_death'), SHARD_DURATION)
    end,
}

return {
    trackRiders = trackRiders,
    reactToRiderChanges = reactToRiderChanges,
    protectFreshRiders = protectFreshRiders,
    releaseTrails = releaseTrails,
    announceSuddenDeath = announceSuddenDeath,
}
