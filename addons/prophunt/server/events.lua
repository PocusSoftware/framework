local games = core.game
local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')
local game = require('addons.prophunt.server.game')

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local MODELS <const> = PROPHUNT.models
local HIT_DAMAGE <const> = SETTINGS.hitDamage
local SHOT_RANGE <const> = SETTINGS.shotRange
local SHOT_INTERVAL <const> = SETTINGS.shotInterval
local TAUNT_COOLDOWN <const> = SETTINGS.tauntCooldown * 1000
local VARIATIONS <const> = PROPHUNT.variations
local TAUNTS <const> = PROPHUNT.taunts
local PICK_COOLDOWN <const> = 250
local PLACE_COOLDOWN <const> = 30

local prophuntGames = game.games

lib.onServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, function(src, payload)
    local gameId, prophunt = game.hiddenPropGame(src)
    local index, variation = payload.index, payload.variation
    if not prophunt or MODELS[index] == nil or variation < 0 or variation >= VARIATIONS then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.picked[src] or 0) < PICK_COOLDOWN then
        return
    end
    prophunt.picked[src] = now

    prophunt.disguises[src] = { model = index, variation = variation, placed = false, heading = 0.0 }
    game.broadcastState(gameId --[[@as integer]])
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_PLACED, function(src, payload)
    local gameId, prophunt = game.hiddenPropGame(src)
    local disguise = prophunt and prophunt.disguises[src]
    local heading = payload.heading
    if not prophunt or not disguise or heading ~= heading or math.abs(heading) > 3600.0 then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.placedAt[src] or 0) < PLACE_COOLDOWN then
        return
    end
    prophunt.placedAt[src] = now

    disguise.placed = payload.placed
    disguise.heading = heading % 360.0
    game.broadcastState(gameId --[[@as integer]])
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, function(src, payload)
    local gameId, prophunt = game.hiddenPropGame(src)
    if not prophunt or TAUNTS[payload.sound] == nil then
        return
    end

    if GetGameTimer() - (prophunt.taunted[src] or -TAUNT_COOLDOWN) < TAUNT_COOLDOWN then
        return
    end
    game.taunt(gameId --[[@as integer]], prophunt, src, payload.sound)
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_SHOT, function(src, payload)
    local gameId = games.getFromPlayer(src)
    if not gameId then return end
    local prophunt = prophuntGames[gameId]
    local target = payload.target
    if not prophunt or prophunt.round == 0 or prophunt.hiding or prophunt.allFound or game.sideOf(src) ~= 'hunters' then
        return
    end
    if games.getFromPlayer(target) ~= gameId or game.sideOf(target) ~= 'props' or prophunt.found[target] or not prophunt.disguises[target] then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.shot[src] or 0) < SHOT_INTERVAL then
        return
    end

    local hunterPed, propPed = GetPlayerPed(tostring(src)), GetPlayerPed(tostring(target))
    if hunterPed == 0 or propPed == 0 or GetEntityHealth(hunterPed) <= 0 then
        return
    end
    if #(GetEntityCoords(hunterPed) - GetEntityCoords(propPed)) > SHOT_RANGE then
        return
    end
    prophunt.shot[src] = now

    games.creditDeath(target, src)
    lib.emitClient(target, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = HIT_DAMAGE })
    game.emitAll(gameId, lib.CLIENT_EVENT.PROPHUNT_HIT, { target = target, hunter = src })
end)

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId, prophunt = game.hiddenPropGame(src)
    if not prophunt or prophunt.disguises[src] then
        return
    end

    prophunt.disguises[src] = { model = math.random(#MODELS), variation = 0, placed = false, heading = 0.0 }
    game.broadcastState(gameId --[[@as integer]])
end)

AddEventHandler('weaponDamageEvent', function(attacker)
    local gameId = games.getFromPlayer(attacker)
    if gameId and prophuntGames[gameId] then
        CancelEvent()
    end
end)
