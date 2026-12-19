---@class GameModeOptions
---@field quickActions boolean? Enable quick actions.

local Config = require('addons.quickactions.config.shared')

local COOLDOWN_MS <const> = Config.QuickActions.cooldown * 1000
local PROGRESS_MS <const> = Config.QuickActions.progressDuration * 1000

local SKEL_R_HAND <const> = 0xDEAD
local HELD_PROP_MODELS <const> = { [`prop_ld_health_pack`] = true, [`prop_bodyarmour_03`] = true }

local cooldown = lib.cooldown(COOLDOWN_MS)
local actionInProgress = { health = false, armour = false }

---@param model integer
---@param pos vector3
---@param rot vector3
---@return integer
local function attachHeldProp(model, pos, rot)
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end

    local ped = lib.cache.ped
    local prop = CreateObject(model, 0.0, 0.0, 0.0, true, true, false)
    local boneIndex = GetPedBoneIndex(ped, SKEL_R_HAND)

    AttachEntityToEntity(prop, ped, boneIndex, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, true, true, false, true, 2, true)
    SetModelAsNoLongerNeeded(model)

    return prop
end

---@param prop integer?
local function removeHeldProp(prop)
    if prop and DoesEntityExist(prop) then
        DeleteEntity(prop)
    end
end

---@return boolean
local function inAllowedMode()
    return core.gamemode.option('quickActions') == true
end

---@param opts { key: 'health'|'armour', progress: table, prop: { model: integer, pos: vector3, rot: vector3 }? }
local function performAction(opts)
    local key = opts.key

    if not inAllowedMode() then
        lib.notify({ title = lib.locale('quickactions.unavailable_title'), description = lib.locale('quickactions.unavailable'), type = 'error' })
        return
    end

    if actionInProgress[key] then
        lib.notify({ title = lib.locale('quickactions.in_progress_title'), description = lib.locale('quickactions.in_progress'), type = 'error' })
        return
    end

    local remaining, startedAt = cooldown:remaining(key)

    if remaining > 0 then
        lib.notify({
            title = lib.locale('quickactions.cooldown_title'),
            description = lib.locale('quickactions.cooldown', key, math.ceil(remaining / 1000)),
            type = 'error',
        })
        return
    end

    actionInProgress[key] = true

    ---@type integer?
    local prop
    if opts.prop then
        prop = attachHeldProp(opts.prop.model, opts.prop.pos, opts.prop.rot)
    end

    local completed = lib.progressBar(opts.progress)

    removeHeldProp(prop)

    if completed and lib.callback.await(lib.CALLBACK.USE_QUICK_ACTION, key) then
        cooldown:use(key, nil, startedAt)
        if key == 'health' then
            SetEntityHealth(lib.cache.ped, GetEntityMaxHealth(lib.cache.ped))
        else
            SetPedArmour(lib.cache.ped, Config.QuickActions.armour)
        end
        lib.notify({ title = lib.locale('quickactions.completed_title'), description = lib.locale('quickactions.completed', key), type = 'success' })
    end

    actionInProgress[key] = false
end

local function setHealth()
    performAction({
        key = 'health',
        progress = {
            duration = PROGRESS_MS,
            label = lib.locale('quickactions.using_medkit'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, combat = true, move = true, sprint = true },
            anim = { dict = 'anim@heists@narcotics@funding@gang_idle', clip = 'gang_chatting_idle01' },
        },
        ---@diagnostic disable-next-line: assign-type-mismatch
        prop = { model = `prop_ld_health_pack`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    })
end

local function setArmour()
    performAction({
        key = 'armour',
        progress = {
            duration = PROGRESS_MS,
            label = lib.locale('quickactions.putting_on_armour'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, combat = true, move = true, sprint = true },
            anim = { dict = 'oddjobs@basejump@ig_15', clip = 'puton_parachute' },
        },
        ---@diagnostic disable-next-line: assign-type-mismatch
        prop = { model = `prop_bodyarmour_03`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    })
end

lib.addKeybind({
    name = 'health',
    description = lib.locale('keybinds.health'),
    defaultKey = 'F1',
    onPressed = setHealth,
})

lib.addKeybind({
    name = 'armour',
    description = lib.locale('keybinds.armour'),
    defaultKey = 'F2',
    onPressed = setArmour,
})

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    local ped = lib.cache.ped
    for _, obj in ipairs(GetGamePool('CObject') --[[@as integer[] ]]) do
        if HELD_PROP_MODELS[GetEntityModel(obj)] and GetEntityAttachedTo(obj) == ped then
            DeleteEntity(obj)
        end
    end
end)
