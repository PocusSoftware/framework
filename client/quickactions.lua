local lastUse = { health = 0, armor = 0 }
local actionInProgress = { health = false, armor = false }

local GetGameTimer = GetGameTimer
local GetEntityMaxHealth = GetEntityMaxHealth
local SetEntityHealth = SetEntityHealth
local GetPlayerMaxArmour = GetPlayerMaxArmour
local SetPedArmour = SetPedArmour

local function useAction(actionType, label, animDict, animClip, propModel)
    local currentTime = GetGameTimer()
    if actionInProgress[actionType] then
        lib.notify({
            title = 'Action in Progress',
            description = 'You are already performing an action.',
            type = 'error',
        })
        return
    end

    if currentTime - lastUse[actionType] < Config.ActioncooldownTime then
        local remainingTime = math.ceil((Config.ActioncooldownTime - (currentTime - lastUse[actionType])) /
            1000)
        lib.notify({
            title = 'Cooldown',
            description = string.format(
                '%s is on cooldown. Try again in %s seconds.', actionType,
                remainingTime),
            type = 'error',
        })
        return
    end

    actionInProgress[actionType] = true

    if lib.progressBar({
            duration = Config.ActionProgressDuration,
            label = label,
            useWhileDead = false,
            canCancel = true,
            disable = {
                car = true,
                combat = true,
                move = true,
                sprint = true,
            },
            anim = {
                dict = animDict,
                clip = animClip,
            },
            prop = {
                model = propModel,
                pos = vec3(0.03, 0.03, 0.02),
                rot = vec3(0.0, 0.0, -1.5),
            },
        }) then
        lastUse[actionType] = currentTime
        lib.notify({
            title = 'Action Completed',
            description = string.format(
                '%s action has been completed successfully.', actionType),
            type = 'success',
        })
    end

    actionInProgress[actionType] = false
end

local function setHealth()
    useAction('health', 'Using Medkit', 'anim@heists@narcotics@funding@gang_idle',
        'gang_chatting_idle01',
        `prop_ld_health_pack`)
    local maxHealth = GetEntityMaxHealth(cache.ped)
    SetEntityHealth(cache.ped, maxHealth)
end

local function setArmour()
    useAction('armor', 'Putting on armour', 'oddjobs@basejump@ig_15',
        'puton_parachute', `prop_bodyarmour_03`)
    local maxArmour = GetPlayerMaxArmour(PlayerId())
    SetPedArmour(cache.ped, maxArmour)
end

lib.addKeybind({
    name = 'health',
    description = 'Use Medkit',
    defaultKey = 'F1',
    onPressed = function()
        setHealth()
    end,
})

lib.addKeybind({
    name = 'armour',
    description = 'Use Armour',
    defaultKey = 'F2',
    onPressed = function()
        setArmour()
    end,
})
