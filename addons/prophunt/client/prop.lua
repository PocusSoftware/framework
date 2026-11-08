local Config = require('addons.prophunt.config.shared')
local state = require('addons.prophunt.client.state')
local objects = require('addons.prophunt.client.objects')
local util = require('addons.prophunt.client.util')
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
local placed = false
---@type number? world heading the next placing faces, taken from a copied object
local placedHeading
---@type { index: integer, variation: integer, heading: number }? copyable object ahead
local lookedAt
local nextLookCheck = 0
---@type integer index into `Prophunt.taunts` the own taunts play
local tauntSound = 1

local prop = {}

local function unfreezeOwn()
    if not placed then return end
    placed = false

    FreezeEntityPosition(lib.cache.ped, false)
    SetEntityCollision(lib.cache.ped, true, true)
end

---@return { index: integer, variation: integer, heading: number }?
local function findLookedAt()
    local hit, coords, entity = util.castCameraRay(PROPHUNT.pickDistance + 6.0, SHAPE_TEST_OBJECTS)
    if not hit or entity == 0 or objects.owners[entity] or #(coords - GetEntityCoords(lib.cache.ped)) > PROPHUNT.pickDistance then
        return nil
    end

    local index = modelIndex[GetEntityModel(entity)]
    if index == nil then return nil end
    return { index = index, variation = GetObjectTextureVariation(entity), heading = GetEntityHeading(entity) }
end

---@param index integer
---@param variation integer
local function pick(index, variation)
    lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, { index = index, variation = variation })
end

---@param place boolean
---@param heading number
local function setPlaced(place, heading)
    local own = state.disguises[lib.cache.serverId]
    if own == nil then return end

    own.placed, own.heading = place, heading
    lib.emitServer(lib.SERVER_EVENT.PROPHUNT_PLACED, { placed = place, heading = heading })

    if place then
        placed = true
        FreezeEntityPosition(lib.cache.ped, true)
        SetEntityCollision(lib.cache.ped, false, false)
    else
        unfreezeOwn()
        SetEntityHeading(lib.cache.ped, heading)
    end
    objects.sync(lib.cache.serverId, own)
end

---@param own ProphuntDisguiseState
local function controlPlaced(own)
    if IsControlJustPressed(0, INPUT_DETONATE) then
        lib.sounds.play('select')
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

function prop.control()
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

    local own = state.disguises[lib.cache.serverId]
    if own == nil then return end

    if util.isOutside(GetEntityCoords(lib.cache.ped)) then
        ui.helpText(lib.locale('prophunt.outside'))
    end

    DisableControlAction(0, INPUT_RELOAD, true)
    if IsDisabledControlJustPressed(0, INPUT_RELOAD) then
        lib.sounds.play('navLeftRight')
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

    if lookedAt then
        ui.helpText(lib.locale('prophunt.copy_hint'))
    end
    if IsControlJustPressed(0, INPUT_CONTEXT) then
        if lookedAt then
            lib.sounds.play('select')
            placedHeading = lookedAt.heading
            pick(lookedAt.index, lookedAt.variation)
        else
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, { sound = tauntSound })
        end
    end

    if IsControlJustPressed(0, INPUT_DETONATE) then
        lib.sounds.play('select')
        setPlaced(true, placedHeading or GetGameplayCamRot(2).z)
    end

    local modelStep = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if modelStep ~= 0 then
        lib.sounds.play('navLeftRight')
        placedHeading = nil
        pick((own.model - 1 + modelStep) % #MODELS + 1, 0)
    end

    local variationStep = IsControlJustPressed(0, INPUT_CELLPHONE_UP) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_DOWN) and -1 or 0
    if variationStep ~= 0 then
        lib.sounds.play('navUpDown')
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

---A found prop watches on, unseen and unarmed.
function prop.controlGhost()
    if IsEntityVisible(lib.cache.ped) then
        SetEntityVisible(lib.cache.ped, false, false)
    end
    DisablePlayerFiring(lib.cache.playerId, true)
end

---@param spawned boolean
function prop.onSpawned(spawned)
    if not spawned then
        placed = false
        return
    end

    local own = state.disguises[lib.cache.serverId]
    if own and own.placed then
        setPlaced(false, own.heading)
    end
end

prop.unfreezeOwn = unfreezeOwn

function prop.clearHeading()
    placedHeading = nil
end

function prop.reset()
    unfreezeOwn()
    placedHeading, lookedAt = nil, nil
end

return prop
