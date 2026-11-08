local state = require('addons.prophunt.client.state')
local objects = require('addons.prophunt.client.objects')
local prop = require('addons.prophunt.client.prop')
local hunter = require('addons.prophunt.client.hunter')
local roundHud = require('addons.prophunt.client.hud')
require('addons.prophunt.client.effects')
local syncAll = objects.syncAll
local drawBlindHint, drawRoundHud = roundHud.drawBlindHint, roundHud.draw
local controlHunter = hunter.control
local controlProp, controlGhost = prop.control, prop.controlGhost
local hud = core.hud
local ui = lib.ui

local SYNC_INTERVAL <const> = 100
local SHARD_DURATION <const> = 4000

local nextSync = 0

local function reset()
    prop.reset()
    objects.removeAll()
    state.sides, state.disguises, state.found, state.wins = nil, {}, {}, {}
    state.hiding, state.round, state.rounds, state.hideEndsAt, state.endsAt = false, 0, 0, nil, nil
    roundHud.reset()
    hunter.reset()
end

lib.onCache('spawned', prop.onSpawned)

local startLoop

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_STATE, function(payload)
    if payload.sides == nil then
        reset()
        return
    end

    local newSides, newDisguises, newFound, newWins = {}, {}, {}, {}
    for key, side in pairs(payload.sides) do
        local id = tonumber(key) --[[@as integer]]
        newSides[id] = side
        newDisguises[id] = payload.props[key]
        newFound[id] = payload.found[key] == true
        newWins[id] = payload.wins[key] or 0
    end

    local me = lib.cache.serverId
    local roundStarted = (payload.round or 0) > state.round
    local released = state.hiding and not payload.hiding and not roundStarted
    local justFound = not state.found[me] and newFound[me]

    local own, ownNew = state.disguises[me], newDisguises[me]
    if own and ownNew and own.model == ownNew.model and own.variation == ownNew.variation then
        ownNew.placed, ownNew.heading = own.placed, own.heading
    end

    state.sides, state.disguises, state.found, state.wins = newSides, newDisguises, newFound, newWins
    state.hiding, state.round, state.rounds = payload.hiding == true, payload.round or 0, payload.rounds or 0
    state.hideEndsAt = payload.hideLeft and GetGameTimer() + payload.hideLeft or nil
    state.endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    startLoop()

    if not newDisguises[me]?.placed then
        prop.unfreezeOwn()
    end
    roundHud.rebuild()
    hunter.refreshOutside()
    objects.syncAll()

    local colours = hud.HUD_COLOURS
    if roundStarted then
        lib.sounds.play('roundStart')
        prop.clearHeading()
        local hunting = newSides[me] == 'hunters'
        ui.midsized(lib.locale('ui.round', state.round), lib.locale(hunting and 'prophunt.round_hunt' or 'prophunt.round_hide'), hunting and colours.red or colours.blue, SHARD_DURATION)
    elseif released then
        lib.sounds.play('go')
        ui.midsized(lib.locale('prophunt.released_title'), lib.locale(newSides[me] == 'hunters' and 'prophunt.released_hunt' or 'prophunt.released_hide'), colours.red, SHARD_DURATION)
    elseif justFound then
        local othersHidden = false
        for serverId, side in pairs(newSides) do
            if side == 'props' and not newFound[serverId] then othersHidden = true end
        end
        ui.shard(lib.locale('prophunt.found_title'), lib.locale(othersHidden and 'prophunt.found' or 'prophunt.found_last'), SHARD_DURATION)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    objects.removeAll()
end)

startLoop = lib.activeLoop(function() return state.sides end, function()
    local now = GetGameTimer()
    if now >= nextSync then
        nextSync = now + SYNC_INTERVAL
        syncAll()
    end

    local sides = state.sides
    local side = sides and sides[lib.cache.serverId]
    if side == 'hunters' and state.hiding then
        drawBlindHint(now)
    end
    drawRoundHud(now)

    if side == 'hunters' then
        controlHunter()
    elseif side == 'props' and lib.cache.spawned then
        if state.found[lib.cache.serverId] then
            controlGhost()
        else
            controlProp()
        end
    end
end)
