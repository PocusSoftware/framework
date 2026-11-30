local Config = require('addons.prophunt.config.shared')
local prophunt = require('addons.prophunt.shared.components')
local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')
local util = require('addons.prophunt.client.util')

local ecsCore = lib.ecs.core
local ui = lib.ui

local PROPHUNT <const> = Config.Prophunt
local MODELS <const> = PROPHUNT.models
local VARIATIONS <const> = PROPHUNT.variations
local TAUNTS <const> = PROPHUNT.taunts
local SHAPE_TEST_OBJECTS <const> = 16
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

---@type table<integer, integer> model hash -> index into `Prophunt.models`
local modelIndex = {}
for i = 1, #MODELS do
    modelIndex[joaat(MODELS[i])] = i
end

---@type InstructionalButton[]?
local propButtons
---@type InstructionalButton[]?
local placedButtons

---@param locals ProphuntLocalStore
---@param slot integer
local function unfreezeOwn(locals, slot)
    if not locals.placed[slot] then return end
    locals.placed[slot] = false

    FreezeEntityPosition(lib.cache.ped, false)
    SetEntityCollision(lib.cache.ped, true, true)
end

---@param locals ProphuntLocalStore
---@param slot integer
---@param place boolean
---@param heading number
local function setPlaced(locals, slot, place, heading)
    locals.heading[slot] = heading
    lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PLACED, { placed = place, heading = heading })

    if place then
        locals.placed[slot] = true
        FreezeEntityPosition(lib.cache.ped, true)
        SetEntityCollision(lib.cache.ped, false, false)
    else
        unfreezeOwn(locals, slot)
        SetEntityHeading(lib.cache.ped, heading)
    end
    locals.syncOwn[slot] = true
end

---@param ctx EcsContext
---@param locals ProphuntLocalStore
---@param slot integer
---@return boolean
local function findLookedAt(ctx, locals, slot)
    local hit, coords, entity = util.castCameraRay(PROPHUNT.pickDistance + 6.0, SHAPE_TEST_OBJECTS)
    if not hit or entity == 0 or #(coords - GetEntityCoords(lib.cache.ped)) > PROPHUNT.pickDistance then
        return false
    end

    local store = ctx.view(client.DisguiseObject) --[[@as ProphuntDisguiseObjectStore]]
    if objects.ownerOf(store, ctx.view(ecsCore.GameObject), entity) then return false end

    local index = modelIndex[GetEntityModel(entity)]
    if index == nil then return false end

    locals.lookedIndex[slot] = index
    locals.lookedVariation[slot] = GetObjectTextureVariation(entity)
    locals.lookedHeading[slot] = GetEntityHeading(entity)
    return true
end

---@param locals ProphuntLocalStore
---@param slot integer
local function controlPlaced(locals, slot)
    local heading = locals.heading[slot]
    if IsControlJustPressed(0, INPUT_DETONATE) then
        lib.sounds.play('select')
        setPlaced(locals, slot, false, heading)
        return
    end

    local step = IsControlJustPressed(0, INPUT_CURSOR_SCROLL_UP) and ROTATE_STEP or IsControlJustPressed(0, INPUT_CURSOR_SCROLL_DOWN) and -ROTATE_STEP or 0.0
    if step ~= 0.0 then
        setPlaced(locals, slot, true, (heading + step) % 360.0)
    end

    placedButtons = placedButtons or {
        { control = INPUT_DETONATE, label = lib.locale('prophunt.button_move') },
        { control = INPUT_CURSOR_SCROLL_UP, label = lib.locale('prophunt.button_rotate') },
        { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_taunt', TAUNTS[locals.tauntSound[slot]].label) },
        { control = INPUT_RELOAD, label = lib.locale('prophunt.button_taunt_next') },
    }
    ui.instructional(placedButtons)
end

---@type EcsSystemSpec
local controlProp = {
    name = 'ControlProp',
    query = { with = { client.Local } },
    reads = { prophunt.Disguise, client.DisguiseObject, ecsCore.GameObject },
    writes = { client.Local },
    run = function(ctx)
        if ctx.count == 0 then return end

        local me = ctx.entities[1]
        if lib.cache.gameTeam ~= 'props' or not lib.cache.spawned or ctx.has(me, prophunt.Found) then return end

        if IsEntityVisible(lib.cache.ped) then
            SetEntityVisible(lib.cache.ped, false, false)
        end

        DisableControlAction(0, INPUT_ATTACK, true)
        DisableControlAction(0, INPUT_MELEE_ATTACK_LIGHT, true)
        DisableControlAction(0, INPUT_MELEE_ATTACK_HEAVY, true)
        DisableControlAction(0, INPUT_MELEE_ATTACK_ALTERNATE, true)
        for i = 1, #WEAPON_WHEEL_INPUTS do
            DisableControlAction(0, WEAPON_WHEEL_INPUTS[i], true)
        end
        HideHudComponentThisFrame(19)

        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        local dslot = disguises.slot[me]
        if dslot == nil then return end

        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local slot = locals.slot[me]

        if util.isOutside(GetEntityCoords(lib.cache.ped)) then
            ui.helpText(lib.locale('prophunt.outside'))
        end

        DisableControlAction(0, INPUT_RELOAD, true)
        if IsDisabledControlJustPressed(0, INPUT_RELOAD) then
            lib.sounds.play('navLeftRight')
            locals.tauntSound[slot] = locals.tauntSound[slot] % #TAUNTS + 1
            propButtons, placedButtons = nil, nil
        end

        if locals.placed[slot] then
            if IsControlJustPressed(0, INPUT_CONTEXT) then
                lib.emitServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, { sound = locals.tauntSound[slot] })
            end
            controlPlaced(locals, slot)
            return
        end

        local now = GetGameTimer()
        local looked = locals.lookedIndex[slot] ~= 0
        if now >= locals.nextLookCheckAt[slot] then
            locals.nextLookCheckAt[slot] = now + LOOK_CHECK
            looked = findLookedAt(ctx, locals, slot)
            if not looked then locals.lookedIndex[slot] = 0 end
        end

        if looked then
            ui.helpText(lib.locale('prophunt.copy_hint'))
        end
        if IsControlJustPressed(0, INPUT_CONTEXT) then
            if looked then
                lib.sounds.play('select')
                locals.hasPlacedHeading[slot], locals.placedHeading[slot] = true, locals.lookedHeading[slot]
                lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = locals.lookedIndex[slot], variation = locals.lookedVariation[slot] })
            else
                lib.emitServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, { sound = locals.tauntSound[slot] })
            end
        end

        if IsControlJustPressed(0, INPUT_DETONATE) then
            lib.sounds.play('select')
            setPlaced(locals, slot, true, locals.hasPlacedHeading[slot] and locals.placedHeading[slot] or GetGameplayCamRot(2).z)
        end

        local model, variation = disguises.model[dslot], disguises.variation[dslot]
        local modelStep = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
        if modelStep ~= 0 then
            lib.sounds.play('navLeftRight')
            locals.hasPlacedHeading[slot] = false
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = (model - 1 + modelStep) % #MODELS + 1, variation = 0 })
        end

        local variationStep = IsControlJustPressed(0, INPUT_CELLPHONE_UP) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_DOWN) and -1 or 0
        if variationStep ~= 0 then
            lib.sounds.play('navUpDown')
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = model, variation = (variation + variationStep) % VARIATIONS })
        end

        propButtons = propButtons or {
            { control = INPUT_DETONATE, label = lib.locale('prophunt.button_place') },
            { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_taunt', TAUNTS[locals.tauntSound[slot]].label) },
            { control = INPUT_RELOAD, label = lib.locale('prophunt.button_taunt_next') },
            { control = INPUT_CELLPHONE_UP, label = lib.locale('prophunt.button_variation') },
            { control = INPUT_CELLPHONE_LEFT, label = lib.locale('prophunt.button_previous') },
            { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('prophunt.button_next') },
        }
        ui.instructional(propButtons)
    end,
}

---@type EcsSystemSpec
local controlGhost = {
    name = 'ControlGhost',
    query = { with = { client.Local } },
    run = function(ctx)
        if ctx.count == 0 or lib.cache.gameTeam ~= 'props' or not lib.cache.spawned or not ctx.has(ctx.entities[1], prophunt.Found) then return end

        if IsEntityVisible(lib.cache.ped) then
            SetEntityVisible(lib.cache.ped, false, false)
        end
        DisablePlayerFiring(lib.cache.playerId, true)
    end,
}

---@type EcsSystemSpec
local releaseOwnPlacement = {
    name = 'ReleaseOwnPlacement',
    query = { with = { client.Local } },
    writes = { client.Local },
    run = function(ctx)
        if ctx.count == 0 then return end

        local me = ctx.entities[1]
        if not ctx.has(me, prophunt.Disguise) then
            local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
            unfreezeOwn(locals, locals.slot[me])
        end
    end,
}

---@type EcsSystemSpec
local resetPlacementOnSpawn = {
    name = 'ResetPlacementOnSpawn',
    query = { with = { client.Local } },
    receives = { client.SpawnedChanged },
    reads = { prophunt.Disguise },
    writes = { client.Local },
    run = function(ctx)
        local changes = ctx.received(client.SpawnedChanged)
        if changes.count == 0 or ctx.count == 0 then return end

        local me = ctx.entities[1]
        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        local slot, dslot = locals.slot[me], disguises.slot[me]
        for i = 1, changes.count do
            if not changes.spawned[i] then
                locals.placed[slot] = false
            elseif dslot and disguises.placed[dslot] then
                setPlaced(locals, slot, false, disguises.heading[dslot])
            end
        end
    end,
}

return {
    controlProp = controlProp,
    controlGhost = controlGhost,
    releaseOwnPlacement = releaseOwnPlacement,
    resetPlacementOnSpawn = resetPlacementOnSpawn,
}
