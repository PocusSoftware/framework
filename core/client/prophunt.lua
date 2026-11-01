local Config = require('core.shared.config')
local hud = require('core.shared.hud')
local ui = lib.ui

local PROPHUNT <const> = Config.Prophunt
local MODELS <const> = PROPHUNT.models
local VARIATIONS <const> = PROPHUNT.variations
local TAUNTS <const> = PROPHUNT.taunts
local AUDIO_BANK_TIMEOUT <const> = 1000
local SYNC_INTERVAL <const> = 100
local SHARD_DURATION <const> = 4000
local PED_FEET <const> = 1.0 -- metres from a standing ped's origin down to its feet
local SHOT_DISTANCE <const> = 150.0
local SHAPE_TEST_OBJECTS <const> = 16
local SHAPE_TEST_SHOT <const> = 1 | 2 | 8 | 16 -- world, vehicles, peds, objects
local MARKER_ARROW <const> = 2
local INPUT_ATTACK <const> = 24
local INPUT_CONTEXT <const> = 38
local INPUT_RELOAD <const> = 45
local INPUT_DETONATE <const> = 47
local INPUT_MELEE_ATTACK_LIGHT <const> = 140
local INPUT_MELEE_ATTACK_HEAVY <const> = 141
local INPUT_MELEE_ATTACK_ALTERNATE <const> = 142
local INPUT_CELLPHONE_UP <const> = 172
local INPUT_CELLPHONE_DOWN <const> = 173
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175
local INPUT_NEXT_WEAPON <const> = 15
local INPUT_WEAPON_WHEEL_NEXT <const> = 16
local INPUT_WEAPON_WHEEL_PREV <const> = 17
local INPUT_SELECT_WEAPON <const> = 37
local INPUT_WEAPON_WHEEL_UD <const> = 99
local INPUT_WEAPON_WHEEL_LR <const> = 100
local INPUT_SELECT_NEXT_WEAPON <const> = 261
local INPUT_SELECT_PREV_WEAPON <const> = 262
local INPUT_CURSOR_SCROLL_UP <const> = 241
local INPUT_CURSOR_SCROLL_DOWN <const> = 242
local LOOK_CHECK <const> = 250
local WEAPON_WHEEL_INPUTS <const> = {
    INPUT_NEXT_WEAPON, 14, INPUT_WEAPON_WHEEL_NEXT, INPUT_WEAPON_WHEEL_PREV, INPUT_SELECT_WEAPON,
    INPUT_WEAPON_WHEEL_UD, INPUT_WEAPON_WHEEL_LR, INPUT_SELECT_NEXT_WEAPON, INPUT_SELECT_PREV_WEAPON,
}
local ROTATE_STEP <const> = 15.0
local OUTSIDE_RGB <const> = { 255, 60, 60 }
local OUTSIDE_CHECK <const> = 500
-- The locales load before this file, the HUD texts are looked up once instead of every frame.
local TEXTS <const> = {
    hide = lib.locale('prophunt.hud_hide'),
    time = lib.locale('prophunt.hud_time'),
    blindTitle = lib.locale('prophunt.blind_title'),
    blind = lib.locale('prophunt.blind'),
}

---@type table<integer, integer> model hash -> index into `Prophunt.models`
local modelIndex = {}
for i = 1, #MODELS do
    modelIndex[joaat(MODELS[i])] = i
end

---@class ProphuntDisguiseState
---@field model integer index into `Prophunt.models`
---@field variation integer
---@field placed boolean
---@field heading number

---@class ProphuntObject
---@field entity integer local object, every client builds its own
---@field model integer
---@field variation integer
---@field ped integer the ped it hangs on, or stands where while placed
---@field placed boolean
---@field heading number

---@type table<integer, string>? server id -> side, nil outside of prop hunt
local sides
---@type table<integer, ProphuntDisguiseState> server id -> disguise of a hidden prop
local disguises = {}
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
local frozen = false
---@type table<integer, ProphuntObject> server id -> the disguise built on this client
local objects = {}
---@type table<integer, integer> object entity -> server id of its prop
local objectOwners = {}
local nextSync = 0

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
---@type InstructionalButton[]?
local placedButtons
--- The own ped stands frozen as a placed prop.
local placed = false
---@type number? world heading the next placing faces, taken from a copied object
local placedHeading
---@type { index: integer, variation: integer, heading: number }? copyable object ahead
local lookedAt
local nextLookCheck = 0
---@type integer index into `Prophunt.taunts` the own taunts play
local tauntSound = 1

---@param serverId integer
---@return string
local function playerName(serverId)
    return GetPlayerName(GetPlayerFromServerId(serverId))
end

---@return string?
local function mySide()
    return sides and sides[lib.cache.serverId]
end

---@param serverId integer
local function removeObject(serverId)
    local object = objects[serverId]
    if object == nil then return end

    objects[serverId] = nil
    objectOwners[object.entity] = nil
    if DoesEntityExist(object.entity) then
        DeleteEntity(object.entity)
    end
end

--- Lets the own ped go when it stood as a placed prop.
local function unfreezeOwn()
    if not placed then return end
    placed = false

    local ped = lib.cache.ped
    FreezeEntityPosition(ped, false)
    SetEntityCollision(ped, true, true)
end

local function reset()
    unfreezeOwn()
    for serverId in pairs(objects) do
        removeObject(serverId)
    end
    sides, disguises, found, wins, hiding, round, rounds, hideEndsAt, endsAt = nil, {}, {}, {}, false, 0, 0, nil, nil
    bars, outsideProps, placedHeading, lookedAt = {}, {}, nil, nil
    if frozen then
        FreezeEntityPosition(lib.cache.ped, false)
        frozen = false
    end
end

--- Hangs the disguise under the ped, or stands it on the ground where the ped is.
---@param object ProphuntObject
local function layout(object)
    local entity, ped = object.entity, object.ped
    local min = GetModelDimensions(GetEntityModel(entity))

    if not object.placed then
        FreezeEntityPosition(entity, false)
        AttachEntityToEntity(entity, ped, 0, 0.0, 0.0, -PED_FEET - min.z, 0.0, 0.0, 0.0, false, false, true, false, 2, true)
        return
    end

    DetachEntity(entity, false, false)
    local feet = GetEntityCoords(ped) - vec3(0.0, 0.0, PED_FEET)
    SetEntityCoordsNoOffset(entity, feet.x, feet.y, feet.z - min.z, false, false, false)
    SetEntityHeading(entity, object.heading)
    PlaceObjectOnGroundProperly(entity)
    FreezeEntityPosition(entity, true)
end

--- Builds, changes or moves this client's copy of one prop's disguise.
---@param serverId integer
---@param state ProphuntDisguiseState
local function syncObject(serverId, state)
    local player = GetPlayerFromServerId(serverId)
    local ped = player ~= -1 and GetPlayerPed(player) or 0
    if ped == 0 then
        removeObject(serverId)
        return
    end

    local object = objects[serverId] --[[@as ProphuntObject?]]
    if object and (object.model ~= state.model or not DoesEntityExist(object.entity)) then
        removeObject(serverId)
        object = nil
    end

    if object == nil then
        local name = MODELS[state.model]
        local model = joaat(name) & 0xFFFFFFFF
        if not IsModelInCdimage(model) then
            print(('prophunt: disguise model %s does not exist'):format(name))
            return
        end
        if not HasModelLoaded(model) then
            RequestModel(model)
            return -- built on a later sync, once it loaded
        end

        local position = GetEntityCoords(ped)
        local entity = CreateObjectNoOffset(model, position.x, position.y, position.z, false, false, false)
        SetModelAsNoLongerNeeded(model)
        object = { entity = entity, model = state.model, variation = -1, ped = 0, placed = false, heading = 0.0 }
        objects[serverId] = object
        objectOwners[entity] = serverId
    end

    if object.variation ~= state.variation then
        object.variation = state.variation
        SetObjectTextureVariation(object.entity, state.variation)
    end

    if object.ped ~= ped or object.placed ~= state.placed or object.heading ~= state.heading then
        object.ped, object.placed, object.heading = ped, state.placed, state.heading
        SetEntityNoCollisionEntity(object.entity, ped, false)
        layout(object)
    end
end

--- Every hidden prop's disguise on this client, the found and gone ones removed.
local function syncObjects()
    for serverId in pairs(objects) do
        if disguises[serverId] == nil or found[serverId] then
            removeObject(serverId)
        end
    end
    for serverId, state in pairs(disguises) do
        if not found[serverId] then
            syncObject(serverId, state)
        end
    end
end

---@return vector3 from, vector3 direction of the gameplay camera
local function cameraRay()
    local rotation = GetGameplayCamRot(2)
    local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
    return GetFinalRenderedCamCoord(), vec3(-math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch))
end

---@param distance number
---@param flags integer
---@return boolean hit, vector3 coords, integer entity
local function castCameraRay(distance, flags)
    local from, direction = cameraRay()
    local to = from + direction * distance
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags, lib.cache.ped, 4)
    local _, hit, coords, _, entity = GetShapeTestResult(handle)
    return hit == true or hit == 1, coords, entity
end

--- The copyable world object in front of the camera: close, its model in the list, not a
--- disguise.
---@return { index: integer, variation: integer, heading: number }?
local function findLookedAt()
    local hit, coords, entity = castCameraRay(PROPHUNT.pickDistance + 6.0, SHAPE_TEST_OBJECTS)
    if not hit or entity == 0 or objectOwners[entity] or #(coords - GetEntityCoords(lib.cache.ped)) > PROPHUNT.pickDistance then
        return nil
    end

    local index = modelIndex[GetEntityModel(entity)]
    if index == nil then return nil end
    return { index = index, variation = GetObjectTextureVariation(entity), heading = GetEntityHeading(entity) }
end

---@param position vector3
---@return boolean
local function isOutside(position)
    return #(position.xy - PROPHUNT.center.xy) > PROPHUNT.radius
end

---@param index integer
---@param variation integer
local function pick(index, variation)
    lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = index, variation = variation })
end

--- Stands the own prop still as a placed object, turned to `heading`, or lets it walk on.
--- The state is set here at once, the server sends it on to everyone else.
---@param place boolean
---@param heading number
local function setPlaced(place, heading)
    local own = disguises[lib.cache.serverId]
    if own == nil then return end

    local ped = lib.cache.ped
    own.placed, own.heading = place, heading
    lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PLACED, { placed = place, heading = heading })

    if place then
        placed = true
        FreezeEntityPosition(ped, true)
        SetEntityCollision(ped, false, false)
    else
        unfreezeOwn()
        -- Walking on, the carried disguise keeps facing the way it stood.
        SetEntityHeading(ped, heading)
    end
    syncObject(lib.cache.serverId, own)
end

--- While placed: the mouse wheel turns the disguise, G walks on.
---@param own ProphuntDisguiseState
local function controlPlaced(own)
    if IsControlJustPressed(0, INPUT_DETONATE) then
        ui.sound('select')
        setPlaced(false, own.heading)
        return
    end

    local step = IsControlJustPressed(0, INPUT_CURSOR_SCROLL_UP) and ROTATE_STEP or IsControlJustPressed(0, INPUT_CURSOR_SCROLL_DOWN) and -ROTATE_STEP or 0.0
    if step ~= 0.0 then
        setPlaced(true, (own.heading + step) % 360.0)
    end

    placedButtons = placedButtons or {
        { control = INPUT_DETONATE, label = lib.locale('prophunt.button_move') },
        { control = INPUT_CURSOR_SCROLL_UP, label = lib.locale('prophunt.button_rotate') },
        { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_taunt', TAUNTS[tauntSound].label) },
        { control = INPUT_RELOAD, label = lib.locale('prophunt.button_taunt_next') },
    }
    ui.instructional(placedButtons)
end

--- A hidden prop: no ped to see, no attacks. Picks, copies, places and taunts.
local function controlProp()
    local ped = lib.cache.ped
    if IsEntityVisible(ped) then
        SetEntityVisible(ped, false, false)
    end

    DisableControlAction(0, INPUT_ATTACK, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_LIGHT, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_HEAVY, true)
    DisableControlAction(0, INPUT_MELEE_ATTACK_ALTERNATE, true)
    -- The wheel would open on the mouse wheel, which turns the placed disguise.
    for i = 1, #WEAPON_WHEEL_INPUTS do
        DisableControlAction(0, WEAPON_WHEEL_INPUTS[i], true)
    end
    HideHudComponentThisFrame(19) -- weapon wheel

    local own = disguises[lib.cache.serverId]
    if own == nil then return end

    if isOutside(GetEntityCoords(ped)) then
        ui.helpText(lib.locale('prophunt.outside'))
    end

    -- R picks the next taunt, the buttons show it.
    DisableControlAction(0, INPUT_RELOAD, true)
    if IsDisabledControlJustPressed(0, INPUT_RELOAD) then
        ui.sound('navLeftRight')
        tauntSound = tauntSound % #TAUNTS + 1
        propButtons, placedButtons = nil, nil
    end

    if placed then
        if IsControlJustPressed(0, INPUT_CONTEXT) then
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, { sound = tauntSound })
        end
        controlPlaced(own)
        return
    end

    local now = GetGameTimer()
    if now >= nextLookCheck then
        nextLookCheck = now + LOOK_CHECK
        lookedAt = findLookedAt()
    end

    -- E copies the object ahead, with nothing to copy it taunts.
    if lookedAt then
        ui.helpText(lib.locale('prophunt.copy_hint'))
    end
    if IsControlJustPressed(0, INPUT_CONTEXT) then
        if lookedAt then
            ui.sound('select')
            placedHeading = lookedAt.heading
            pick(lookedAt.index, lookedAt.variation)
        else
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, { sound = tauntSound })
        end
    end

    if IsControlJustPressed(0, INPUT_DETONATE) then
        ui.sound('select')
        setPlaced(true, placedHeading or GetGameplayCamRot(2).z)
    end

    local modelStep = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if modelStep ~= 0 then
        ui.sound('navLeftRight')
        placedHeading = nil
        pick((own.model - 1 + modelStep) % #MODELS + 1, 0)
    end

    local variationStep = IsControlJustPressed(0, INPUT_CELLPHONE_UP) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_DOWN) and -1 or 0
    if variationStep ~= 0 then
        ui.sound('navUpDown')
        pick(own.model, (own.variation + variationStep) % VARIATIONS)
    end

    propButtons = propButtons or {
        { control = INPUT_DETONATE, label = lib.locale('prophunt.button_place') },
        { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_taunt', TAUNTS[tauntSound].label) },
        { control = INPUT_RELOAD, label = lib.locale('prophunt.button_taunt_next') },
        { control = INPUT_CELLPHONE_UP, label = lib.locale('prophunt.button_variation') },
        { control = INPUT_CELLPHONE_LEFT, label = lib.locale('prophunt.button_previous') },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('prophunt.button_next') },
    }
    ui.instructional(propButtons)
end

--- The hidden prop a shot hit, by their disguise or their ped.
---@param entity integer
---@return integer? serverId
local function propHit(entity)
    if entity == 0 then return nil end

    local owner = objectOwners[entity]
    if owner then return owner end

    for serverId in pairs(disguises) do
        if not found[serverId] and GetPlayerPed(GetPlayerFromServerId(serverId)) == entity then
            return serverId
        end
    end
    return nil
end

--- Points out props that left the area with an arrow above them. Who is outside is only
--- checked twice a second, the arrows are drawn every frame.
local function markOutsideProps()
    local now = GetGameTimer()
    if now >= nextOutsideCheck then
        nextOutsideCheck = now + OUTSIDE_CHECK
        outsideProps = {}
        for _, object in pairs(objects) do
            if DoesEntityExist(object.entity) and isOutside(GetEntityCoords(object.entity)) then
                outsideProps[#outsideProps + 1] = object.entity
            end
        end
    end

    for i = 1, #outsideProps do
        local entity = outsideProps[i]
        if DoesEntityExist(entity) then
            local position = GetEntityCoords(entity)
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(MARKER_ARROW, position.x, position.y, position.z + 2.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 1.0, 1.0, 1.0, OUTSIDE_RGB[1], OUTSIDE_RGB[2], OUTSIDE_RGB[3], 200, true, true, 2, false, nil, nil, false)
        end
    end
end

--- Hunters wait blind and frozen while the props hide. Then their weapons deal no damage of
--- their own: a shot along the crosshair that hits a disguise is reported, any other costs
--- them health.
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
        local _, _, entity = castCameraRay(SHOT_DISTANCE, SHAPE_TEST_SHOT)
        local target = propHit(entity)
        if target then
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_SHOT, { target = target })
        else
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

---@param text string
---@param y number
---@param scale number
local function drawCentredText(text, y, scale)
    SetTextScale(scale, scale)
    SetTextCentre(true)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.5, y)
end

--- Says on the black screen why it is black and how long it stays.
---@param now integer
local function drawBlindHint(now)
    drawCentredText(TEXTS.blindTitle, 0.4, 0.9)
    drawCentredText(TEXTS.blind, 0.47, 0.45)
    if hideEndsAt then
        drawCentredText(hud.formatTime(hideEndsAt - now), 0.52, 0.7)
    end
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
---@param now integer
local function drawHud(now)
    if round == 0 then return end

    if hiding and hideEndsAt then
        ui.timerBar(1, TEXTS.hide, hud.formatTime(hideEndsAt - now))
    elseif endsAt then
        local left = endsAt - now
        ui.timerBar(1, TEXTS.time, hud.formatTime(left))
        ui.timerWarning('prophunt', left)
    end

    for i = 1, #bars do
        ui.timerBar(i + 1, bars[i].title, bars[i].value)
    end
end

-- A new ped carries the disguise again, a placed one walks on.
lib.onCache('spawned', function(spawned)
    if not spawned then
        placed = false
        return
    end

    local own = disguises[lib.cache.serverId]
    if own and own.placed then
        setPlaced(false, own.heading)
    end
end)

-- The loop further down, it only runs while the mode does.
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
    local roundStarted = (payload.round or 0) > round
    local released = hiding and not payload.hiding and not roundStarted
    local justFound = not found[me] and newFound[me]

    -- The own placing is set at once, a state sent before it arrived must not undo it.
    local own, ownNew = disguises[me], newDisguises[me]
    if own and ownNew and own.model == ownNew.model and own.variation == ownNew.variation then
        ownNew.placed, ownNew.heading = own.placed, own.heading
    end

    sides, disguises, found, wins = newSides, newDisguises, newFound, newWins
    hiding, round, rounds = payload.hiding == true, payload.round or 0, payload.rounds or 0
    hideEndsAt = payload.hideLeft and GetGameTimer() + payload.hideLeft or nil
    endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    startLoop()

    if not disguises[me]?.placed then
        unfreezeOwn()
    end
    bars = buildBars()
    nextOutsideCheck = 0
    syncObjects()

    local colours = hud.HUD_COLOURS
    if roundStarted then
        ui.sound('roundStart')
        placedHeading = nil
        local hunting = sides[me] == 'hunters'
        ui.midsized(lib.locale('ui.round', round), lib.locale(hunting and 'prophunt.round_hunt' or 'prophunt.round_hide'), hunting and colours.red or colours.blue, SHARD_DURATION)
    elseif released then
        ui.sound('go')
        ui.midsized(lib.locale('prophunt.released_title'), lib.locale(sides[me] == 'hunters' and 'prophunt.released_hunt' or 'prophunt.released_hide'), colours.red, SHARD_DURATION)
    elseif justFound then
        local othersHidden = false
        for serverId, side in pairs(sides) do
            if side == 'props' and not found[serverId] then othersHidden = true end
        end
        ui.shard(lib.locale('prophunt.found_title'), lib.locale(othersHidden and 'prophunt.found' or 'prophunt.found_last'), SHARD_DURATION)
    end
end)

--- Plays a taunt sound from the prop's disguise, so it moves along with it.
---@param sound { name: string, set: string?, bank: string?, duration: integer? }
---@param entity integer
local function playTaunt(sound, entity)
    if sound.bank then
        local timeout = GetGameTimer() + AUDIO_BANK_TIMEOUT
        while not RequestScriptAudioBank(sound.bank, false) and GetGameTimer() < timeout do Wait(0) end
    end
    if not DoesEntityExist(entity) then return end

    local soundId = sound.duration and GetSoundId() or -1
    ---@diagnostic disable-next-line: param-type-mismatch
    PlaySoundFromEntity(soundId, sound.name, entity, sound.set, false, 0)
    if soundId ~= -1 then
        Wait(sound.duration)
        StopSound(soundId)
        ReleaseSoundId(soundId)
    end
end

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_TAUNTED, function(payload)
    local sound = TAUNTS[payload.sound]
    local player = GetPlayerFromServerId(payload.player)
    if sound == nil or player == -1 then return end

    local object = objects[payload.player]
    local entity = object and DoesEntityExist(object.entity) and object.entity or GetPlayerPed(player)
    if #(GetEntityCoords(entity) - GetEntityCoords(lib.cache.ped)) > PROPHUNT.tauntRange then return end

    if sound.bank or sound.duration then
        CreateThread(function()
            playTaunt(sound, entity)
        end)
    else
        playTaunt(sound, entity)
    end
end)

--- A hit on a prop is seen and heard: sparks on the disguise, a hit sound for the hunter.
lib.onClient(lib.CLIENT_EVENT.PROPHUNT_HIT, function(payload)
    local object = objects[payload.target]
    local ped = GetPlayerPed(GetPlayerFromServerId(payload.target))
    local entity = object and DoesEntityExist(object.entity) and object.entity or ped
    if entity ~= 0 then
        local position = GetEntityCoords(entity)
        for _, effect in ipairs(PROPHUNT.hitEffects) do
            CreateThread(function()
                RequestNamedPtfxAsset(effect.asset)
                local timeout = GetGameTimer() + 1000
                while not HasNamedPtfxAssetLoaded(effect.asset) and GetGameTimer() < timeout do Wait(0) end
                UseParticleFxAsset(effect.asset)
                StartParticleFxNonLoopedAtCoord(effect.name, position.x, position.y, position.z + 0.5, 0.0, 0.0, 0.0, effect.scale, false, false, false)
            end)
        end
    end

    if payload.hunter == lib.cache.serverId then
        local sound = PROPHUNT.hitSound
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    for serverId in pairs(objects) do
        removeObject(serverId)
    end
end)

startLoop = lib.activeLoop(function() return sides end, function()
    local now = GetGameTimer()
    if now >= nextSync then
        nextSync = now + SYNC_INTERVAL
        syncObjects()
    end

    local side = mySide()
    -- The hunters wait blind, the timer bars still show above the black.
    if side == 'hunters' and hiding then
        DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
        drawBlindHint(now)
    end
    drawHud(now)

    if side == 'hunters' then
        controlHunter()
    elseif side == 'props' and lib.cache.spawned then
        if found[lib.cache.serverId] then
            controlGhost()
        else
            controlProp()
        end
    end
end)
