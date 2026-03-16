local Config = elib.require('client.config')

local lastUse = { health = 0, armour = 0 }
local actionInProgress = { health = false, armour = false }

---@param key 'health'|'armour'
---@param progressOpts table
---@param onComplete fun()
local function performAction(key, progressOpts, onComplete)
    if actionInProgress[key] then
        lib.notify({ title = 'Action in Progress', description = 'You are already performing an action.', type = 'error' })
        return
    end

    local currentTime = GetGameTimer()
    local remaining = Config.ActioncooldownTime - (currentTime - lastUse[key])

    if remaining > 0 then
        lib.notify({
            title = 'Cooldown',
            description = ('%s is on cooldown. Try again in %s seconds.'):format(key, math.ceil(remaining / 1000)),
            type = 'error',
        })
        return
    end

    actionInProgress[key] = true

    if lib.progressBar(progressOpts) then
        lastUse[key] = currentTime
        onComplete()
        lib.notify({ title = 'Action Completed', description = ('%s action has been completed successfully.'):format(key), type = 'success' })
    end

    actionInProgress[key] = false
end

---@return nil
local function setHealth()
    performAction('health', {
        duration = Config.ActionProgressDuration,
        label = 'Using Medkit',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, combat = true, move = true, sprint = true },
        anim = { dict = 'anim@heists@narcotics@funding@gang_idle', clip = 'gang_chatting_idle01' },
        prop = { model = `prop_ld_health_pack`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    }, function()
        SetEntityHealth(cache.ped, GetEntityMaxHealth(cache.ped))
    end)
end

---@return nil
local function setArmour()
    performAction('armour', {
        duration = Config.ActionProgressDuration,
        label = 'Putting on Armour',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, combat = true, move = true, sprint = true },
        anim = { dict = 'oddjobs@basejump@ig_15', clip = 'puton_parachute' },
        prop = { model = `prop_bodyarmour_03`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    }, function()
        SetPedArmour(cache.ped, GetPlayerMaxArmour(PlayerId()))
    end)
end

lib.addKeybind({
    name = 'health',
    description = 'Use Medkit',
    defaultKey = 'F1',
    onPressed = setHealth,
})

lib.addKeybind({
    name = 'armour',
    description = 'Use Armour',
    defaultKey = 'F2',
    onPressed = setArmour,
})
