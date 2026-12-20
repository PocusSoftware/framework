local world = require('core.config.client').World or {}
---@type integer[]
local hiddenWater = {}
---@type table<string, string>
local removedIpls = {}

local function apply(name, action, ...)
    local ok, err = pcall(action, ...)
    if not ok then
        print(('World.%s failed (%s)'):format(name, err))
    end
    return ok
end

local horizonDisabled = world.disableHorizon and apply('disableHorizon', function()
    DisableWorldhorizonRendering(true)
end)

if world.hideWater then
    apply('hideWater', function()
        for index = 0, GetWaterQuadCount() - 1 do
            local ok, invisible = GetWaterQuadIsInvisible(index)
            if ok and (invisible == 0 or invisible == false) and SetWaterQuadIsInvisible(index, true) then
                hiddenWater[#hiddenWater + 1] = index
            end
        end
    end)
end

---@param names string[]
local function removeIpls(names)
    for i = 1, #names do
        local name = names[i]
        local key = name:lower()
        if not removedIpls[key] and IsIplActive(name) then
            RemoveIpl(name)
            removedIpls[key] = name
        end
    end
end

if world.removeAllIpls then
    apply('removeAllIpls', removeIpls, require('core.client.ipls'))
end

if world.removeIpls and #world.removeIpls > 0 then
    apply('removeIpls', removeIpls, world.removeIpls)
end

if horizonDisabled or #hiddenWater > 0 or next(removedIpls) then
    AddEventHandler('onResourceStop', function(resource)
        if resource ~= lib.cache.resource then return end
        if horizonDisabled then
            apply('disableHorizon', function() DisableWorldhorizonRendering(false) end)
        end
        apply('hideWater', function()
            for _, index in ipairs(hiddenWater) do
                SetWaterQuadIsInvisible(index, false)
            end
        end)
        for _, name in pairs(removedIpls) do
            RequestIpl(name)
        end
    end)
end

lib.tick.add(function()
    SetPlayerStamina(lib.cache.playerId, 100.0)
end, 1200)

SetRandomEventFlag(false)
SetDeepOceanScaler(0.0)
SetPlayerRockstarEditorDisabled(true)
NetworkSetLocalPlayerSyncLookAt(true)
local spawnCoords = GetEntityCoords(lib.cache.ped)
RemoveDecalsInRange(spawnCoords.x, spawnCoords.y, spawnCoords.z, 50.0)

local INPUT_VEH_MOUSE_CONTROL_OVERRIDE <const> = 106

local startNoMouseSteering = lib.activeLoop(function()
    return lib.cache.vehicle and core.gamemode.option('noMouseSteering') == true
end, function()
    DisableControlAction(0, INPUT_VEH_MOUSE_CONTROL_OVERRIDE, true)
end)
lib.onCache('vehicle', startNoMouseSteering)
lib.onCache('game', startNoMouseSteering)
startNoMouseSteering()
