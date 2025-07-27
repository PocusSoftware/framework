local lastUse = { health = 0, armor = 0 }
local actionInProgress = { health = false, armor = false }

local GetGameTimer = GetGameTimer
local GetEntityMaxHealth = GetEntityMaxHealth
local SetEntityHealth = SetEntityHealth
local GetPlayerMaxArmour = GetPlayerMaxArmour
local SetPedArmour = SetPedArmour

local function setHealth()
    local currentTime = GetGameTimer()
    if actionInProgress.health then
        lib.notify({
            title = 'Action in Progress',
            description = 'You are already performing an action.',
            type = 'error',
        })
        return
    end

    if currentTime - lastUse.health < Config.ActioncooldownTime then
        local remainingTime = math.ceil((Config.ActioncooldownTime - (currentTime - lastUse.health)) /
            1000)
        lib.notify({
            title = 'Cooldown',
            description = string.format(
                'health is on cooldown. Try again in %s seconds.', remainingTime),
            type = 'error',
        })
        return
    end

    actionInProgress.health = true

    if lib.progressBar({
            duration = Config.ActionProgressDuration,
            label = 'Using Medkit',
            useWhileDead = false,
            canCancel = true,
            disable = {
                car = true,
                combat = true,
                move = true,
                sprint = true,
            },
            anim = {
                dict = 'anim@heists@narcotics@funding@gang_idle',
                clip = 'gang_chatting_idle01',
            },
            prop = {
                model = `prop_ld_health_pack`,
                pos = vec3(0.03, 0.03, 0.02),
                rot = vec3(0.0, 0.0, -1.5),
            },
        }) then
        lastUse.health = currentTime
        local maxHealth = GetEntityMaxHealth(cache.ped)
        SetEntityHealth(cache.ped, maxHealth)
        lib.notify({
            title = 'Action Completed',
            description = 'health action has been completed successfully.',
            type = 'success',
        })
    end

    actionInProgress.health = false
end

local function setArmour()
    local currentTime = GetGameTimer()
    if actionInProgress.armor then
        lib.notify({
            title = 'Action in Progress',
            description = 'You are already performing an action.',
            type = 'error',
        })
        return
    end

    if currentTime - lastUse.armor < Config.ActioncooldownTime then
        local remainingTime = math.ceil((Config.ActioncooldownTime - (currentTime - lastUse.armor)) /
            1000)
        lib.notify({
            title = 'Cooldown',
            description = string.format(
                'armor is on cooldown. Try again in %s seconds.', remainingTime),
            type = 'error',
        })
        return
    end

    actionInProgress.armor = true

    if lib.progressBar({
            duration = Config.ActionProgressDuration,
            label = 'Putting on armour',
            useWhileDead = false,
            canCancel = true,
            disable = {
                car = true,
                combat = true,
                move = true,
                sprint = true,
            },
            anim = {
                dict = 'oddjobs@basejump@ig_15',
                clip = 'puton_parachute',
            },
            prop = {
                model = `prop_bodyarmour_03`,
                pos = vec3(0.03, 0.03, 0.02),
                rot = vec3(0.0, 0.0, -1.5),
            },
        }) then
        lastUse.armor = currentTime
        local maxArmour = GetPlayerMaxArmour(PlayerId())
        SetPedArmour(cache.ped, maxArmour)
        lib.notify({
            title = 'Action Completed',
            description = 'armor action has been completed successfully.',
            type = 'success',
        })
    end

    actionInProgress.armor = false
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
