local Config = elib.require('client.config')

local lastUse = { health = 0, armour = 0 }
local actionInProgress = { health = false, armour = false }

---@param key 'health'|'armour'
---@param progressOpts table
---@param onComplete fun()
local function performAction(key, progressOpts, onComplete)
    if actionInProgress[key] then
        elib.notify({ title = elib.locale('quickactions.in_progress_title'), description = elib.locale('quickactions.in_progress'), type = 'error' })
        return
    end

    local currentTime = GetGameTimer()
    local remaining = Config.ActioncooldownTime - (currentTime - lastUse[key])

    if remaining > 0 then
        elib.notify({
            title = elib.locale('quickactions.cooldown_title'),
            description = elib.locale('quickactions.cooldown', key, math.ceil(remaining / 1000)),
            type = 'error',
        })
        return
    end

    actionInProgress[key] = true

    if lib.progressBar(progressOpts) then
        lastUse[key] = currentTime
        onComplete()
        elib.notify({ title = elib.locale('quickactions.completed_title'), description = elib.locale('quickactions.completed', key), type = 'success' })
    end

    actionInProgress[key] = false
end


local function setHealth()
    performAction('health', {
        duration = Config.ActionProgressDuration,
        label = elib.locale('quickactions.using_medkit'),
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, combat = true, move = true, sprint = true },
        anim = { dict = 'anim@heists@narcotics@funding@gang_idle', clip = 'gang_chatting_idle01' },
        prop = { model = `prop_ld_health_pack`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    }, function()
        SetEntityHealth(elib.cache.ped, GetEntityMaxHealth(elib.cache.ped))
    end)
end


local function setArmour()
    performAction('armour', {
        duration = Config.ActionProgressDuration,
        label = elib.locale('quickactions.putting_on_armour'),
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, combat = true, move = true, sprint = true },
        anim = { dict = 'oddjobs@basejump@ig_15', clip = 'puton_parachute' },
        prop = { model = `prop_bodyarmour_03`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
    }, function()
        SetPedArmour(elib.cache.ped, GetPlayerMaxArmour(elib.cache.playerId))
    end)
end

elib.addKeybind({
    name = 'health',
    description = elib.locale('keybinds.health'),
    defaultKey = 'F1',
    onPressed = setHealth,
})

elib.addKeybind({
    name = 'armour',
    description = elib.locale('keybinds.armour'),
    defaultKey = 'F2',
    onPressed = setArmour,
})
