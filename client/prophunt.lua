local Config = require('shared.config')
local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')

local PROPHUNT <const> = Config.Prophunt
local MODELS <const> = PROPHUNT.models
local IDLE_WAIT <const> = 500
local CONTROL_TIMEOUT <const> = 3000
local SHARD_DURATION <const> = 4000
local SHAPE_TEST_OBJECTS <const> = 16
local MARKER_ARROW <const> = 2
local INPUT_ATTACK <const> = 24
local INPUT_CONTEXT <const> = 38
local INPUT_MELEE_ATTACK_LIGHT <const> = 140
local INPUT_MELEE_ATTACK_HEAVY <const> = 141
local INPUT_MELEE_ATTACK_ALTERNATE <const> = 142
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175
local OUTSIDE_RGB <const> = { 255, 60, 60 }
local OUTSIDE_CHECK <const> = 500

---@type table<integer, integer> model hash -> index into `Prophunt.models`
local modelIndex = {}
for i = 1, #MODELS do
    modelIndex[joaat(MODELS[i])] = i
end

---@type table<integer, string>? server id -> side, nil outside of prop hunt
local sides
---@type table<integer, integer> server id -> disguise net id
local props = {}
---@type table<integer, boolean>
local found = {}
---@type table<integer, integer>
local wins = {}
local hiding = false
local round = 0
local rounds = 0
---@type number? game timer when the hunters are let go
local hideEndsAt
---@type number? game timer when the round runs out
local endsAt
---@type integer? net id of the disguise attached, or being attached, to the own ped
local attachedNetId
---@type integer? the ped it was attached to, every spawn makes a new one
local attachedPed
local frozen = false
---@class ProphuntBar
---@field title string
---@field value string

---@type ProphuntBar[] round, props left and every player's wins, built when the state changes
local bars = {}
---@type integer[] disguise objects of props outside the area, checked every `OUTSIDE_CHECK` ms
local outsideProps = {}
local nextOutsideCheck = 0
---@type InstructionalButton[]?
local propButtons

local function reset()
    sides, props, found, wins, hiding, round, rounds, hideEndsAt, endsAt = nil, {}, {}, {}, false, 0, 0, nil, nil
    bars, outsideProps = {}, {}
    attachedNetId, attachedPed = nil, nil
    if frozen then
        FreezeEntityPosition(lib.cache.ped, false)
        frozen = false
    end
end

---@return string?
local function mySide()
    return sides and sides[lib.cache.serverId]
end

---@param serverId integer
---@return string
local function playerName(serverId)
    return GetPlayerName(GetPlayerFromServerId(serverId))
end

--- Takes control of the disguise object the server made and pins it under the own ped.
---@param netId integer
local function attachDisguise(netId)
    attachedNetId = netId
    local timeout = GetGameTimer() + CONTROL_TIMEOUT

    while not NetworkDoesEntityExistWithNetworkId(netId) and GetGameTimer() < timeout do
        Wait(50)
    end
    if attachedNetId ~= netId then
        return
    end
    if not NetworkDoesEntityExistWithNetworkId(netId) then
        attachedNetId = nil
        return
    end

    local object = NetToObj(netId)
    while not NetworkHasControlOfEntity(object) and GetGameTimer() < timeout do
        NetworkRequestControlOfEntity(object)
        Wait(50)
    end
    if attachedNetId ~= netId then
        return
    end
    if not NetworkHasControlOfEntity(object) then
        print(('prophunt: no control of disguise %s'):format(netId))
        attachedNetId = nil
        return
    end

    -- The ped's origin is about a metre above its feet, the object sits on the ground.
    local min = GetModelDimensions(GetEntityModel(object))
    local ped = lib.cache.ped
    AttachEntityToEntity(object, ped, 0, 0.0, 0.0, -1.0 - min.z, 0.0, 0.0, 0.0, false, false, true, false, 2, true)
    SetEntityNoCollisionEntity(object, ped, false)
    attachedPed = ped
end

--- Turns into the object in front of the camera, if its model is in the list and it is close.
local function copyLookedAt()
    local from = GetFinalRenderedCamCoord()
    local rotation = GetGameplayCamRot(2)
    local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
    local direction = vec3(-math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch))
    local to = from + direction * (PROPHUNT.pickDistance + 6.0)

    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, SHAPE_TEST_OBJECTS, lib.cache.ped, 4)
    local _, hit, coords, _, entity = GetShapeTestResult(handle)
    if not hit or entity == 0 or #(coords - GetEntityCoords(lib.cache.ped)) > PROPHUNT.pickDistance then
        return
    end

    local index = modelIndex[GetEntityModel(entity)]
    if index then
        sounds.play('select')
        lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = index })
    end
end

---@return integer? index of the own disguise's model
local function currentModel()
    local netId = props[lib.cache.serverId]
    if netId == nil or not NetworkDoesEntityExistWithNetworkId(netId) then
        return nil
    end
    return modelIndex[GetEntityModel(NetToObj(netId))]
end

---@param ped integer
---@return boolean
local function isOutside(ped)
    return #(GetEntityCoords(ped).xy - PROPHUNT.center.xy) > PROPHUNT.radius
end

--- A hidden prop: no ped to see, no attacks, picks and copies disguises.
local function controlProp()
    local ped = lib.cache.ped
    if IsEntityVisible(ped) then
        SetEntityVisible(ped, false, false)
    end

    DisableControlAction(0, INPUT_ATTACK, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_LIGHT, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_HEAVY, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_ALTERNATE, true)

    local netId = props[lib.cache.serverId]
    if netId and (netId ~= attachedNetId or attachedPed ~= nil and attachedPed ~= ped) then
        attachedPed = nil
        CreateThread(function() attachDisguise(netId) end)
    end

    if IsControlJustPressed(0, INPUT_CONTEXT) then
        copyLookedAt()
    end

    local step = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if step ~= 0 then
        sounds.play('navLeftRight')
        local index = currentModel() or 1
        lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = (index - 1 + step) % #MODELS + 1 })
    end

    if isOutside(ped) then
        hud.helpText(lib.locale('prophunt.outside'))
    end

    propButtons = propButtons or {
        { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_copy') },
        { control = INPUT_CELLPHONE_LEFT, label = lib.locale('prophunt.button_previous') },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('prophunt.button_next') },
    }
    hud.instructional(propButtons)
end

--- Whether the entity is a hidden prop, their disguise or their ped.
---@param entity integer
---@return boolean
local function isPropEntity(entity)
    for serverId, netId in pairs(props) do
        if not found[serverId] then
            if NetworkDoesEntityExistWithNetworkId(netId) and NetToObj(netId) == entity then
                return true
            end
            if GetPlayerPed(GetPlayerFromServerId(serverId)) == entity then
                return true
            end
        end
    end
    return false
end

--- Points out props that left the area with an arrow above them. Who is outside is only
--- checked twice a second, the arrows are drawn every frame.
local function markOutsideProps()
    local now = GetGameTimer()
    if now >= nextOutsideCheck then
        nextOutsideCheck = now + OUTSIDE_CHECK
        outsideProps = {}
        for serverId, netId in pairs(props) do
            if not found[serverId] and NetworkDoesEntityExistWithNetworkId(netId) then
                local object = NetToObj(netId)
                if isOutside(object) then
                    outsideProps[#outsideProps + 1] = object
                end
            end
        end
    end

    for i = 1, #outsideProps do
        local object = outsideProps[i]
        if DoesEntityExist(object) then
            local position = GetEntityCoords(object)
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(MARKER_ARROW, position.x, position.y, position.z + 2.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 1.0, 1.0, 1.0, OUTSIDE_RGB[1], OUTSIDE_RGB[2], OUTSIDE_RGB[3], 200, true, true, 2, false, nil, nil, false)
        end
    end
end

--- Hunters wait blind and frozen while the props hide, then every shot that hits no prop
--- costs them health.
local function controlHunter()
    local ped = lib.cache.ped
    -- Every spawn unfreezes the ped, so it is frozen again each frame.
    if hiding and lib.cache.spawned then
        FreezeEntityPosition(ped, true)
        frozen = true
    elseif frozen then
        FreezeEntityPosition(ped, false)
        frozen = false
    end

    if hiding then
        DisablePlayerFiring(lib.cache.playerId, true)
        return
    end

    markOutsideProps()

    if round > 0 and IsPedShooting(ped) then
        local aiming, entity = GetEntityPlayerIsFreeAimingAt(lib.cache.playerId)
        if not aiming or not isPropEntity(entity) then
            ApplyDamageToPed(ped, PROPHUNT.missDamage, false)
        end
    end
end

--- Found props watch the rest of the round unseen.
local function controlGhost()
    local ped = lib.cache.ped
    if IsEntityVisible(ped) then
        SetEntityVisible(ped, false, false)
    end
    DisablePlayerFiring(lib.cache.playerId, true)
end

--- The round, props left, then every player's wins, so a frame only draws them.
---@return ProphuntBar[]
local function buildBars()
    local total, left = 0, 0
    for serverId, side in pairs(sides --[[@as table<integer, string>]]) do
        if side == 'props' then
            total += 1
            if not found[serverId] then left += 1 end
        end
    end

    local list = {
        { title = lib.locale('prophunt.hud_round'), value = ('%d/%d'):format(round, rounds) },
        { title = lib.locale('prophunt.hud_props'), value = ('%d/%d'):format(left, total) },
    }
    for serverId in pairs(sides --[[@as table<integer, string>]]) do
        list[#list + 1] = { title = playerName(serverId), value = lib.locale('prophunt.hud_wins', wins[serverId] or 0) }
    end
    return list
end

--- Time to hide or to seek at the bottom, the prebuilt bars above it.
local function drawHud()
    if round == 0 then return end

    if hiding and hideEndsAt then
        hud.timerBar(1, lib.locale('prophunt.hud_hide'), hud.formatTime(hideEndsAt - GetGameTimer()))
    elseif endsAt then
        hud.timerBar(1, lib.locale('prophunt.hud_time'), hud.formatTime(endsAt - GetGameTimer()))
        sounds.timerWarning('prophunt', endsAt - GetGameTimer())
    end

    for i = 1, #bars do
        hud.timerBar(i + 1, bars[i].title, bars[i].value)
    end
end

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_STATE, function(payload)
    if payload.sides == nil then
        reset()
        return
    end

    local newSides, newProps, newFound, newWins = {}, {}, {}, {}
    for key, side in pairs(payload.sides) do
        local id = tonumber(key) --[[@as integer]]
        newSides[id] = side
        newProps[id] = payload.props[key]
        newFound[id] = payload.found[key] == true
        newWins[id] = payload.wins[key] or 0
    end

    local me = lib.cache.serverId
    local roundStarted = (payload.round or 0) > round
    local released = hiding and not payload.hiding and not roundStarted
    local justFound = not found[me] and newFound[me]

    sides, props, found, wins = newSides, newProps, newFound, newWins
    hiding, round, rounds = payload.hiding == true, payload.round or 0, payload.rounds or 0
    hideEndsAt = payload.hideLeft and GetGameTimer() + payload.hideLeft or nil
    endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    if props[me] == nil then
        attachedNetId, attachedPed = nil, nil
    end
    bars = buildBars()
    nextOutsideCheck = 0

    local colours = hud.HUD_COLOURS
    if roundStarted then
        sounds.play('roundStart')
        local hunting = sides[me] == 'hunters'
        hud.midsized(lib.locale('ui.round', round), lib.locale(hunting and 'prophunt.round_hunt' or 'prophunt.round_hide'), hunting and colours.red or colours.blue, SHARD_DURATION)
    elseif released then
        sounds.play('go')
        hud.midsized(lib.locale('prophunt.released_title'), lib.locale(sides[me] == 'hunters' and 'prophunt.released_hunt' or 'prophunt.released_hide'), colours.red, SHARD_DURATION)
    elseif justFound then
        hud.shard(lib.locale('prophunt.found_title'), lib.locale('prophunt.found'), SHARD_DURATION)
    end
end)

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_HIT, function(payload)
    ApplyDamageToPed(lib.cache.ped, payload.damage, false)
end)

CreateThread(function()
    while true do
        if not sides then
            Wait(IDLE_WAIT)
        else
            local side = mySide()
            -- The hunters wait blind, the timer bars still show above the black.
            if side == 'hunters' and hiding then
                DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
            end
            drawHud()

            if side == 'hunters' then
                controlHunter()
            elseif side == 'props' and lib.cache.spawned then
                if found[lib.cache.serverId] then
                    controlGhost()
                else
                    controlProp()
                end
            end

            Wait(0)
        end
    end
end)
