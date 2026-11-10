local Clothing = require('core.shared.clothing')

---@param model number
---@return boolean
local function isFreemodeModel(model)
    return model == `mp_m_freemode_01` or model == `mp_f_freemode_01`
end

local savedAppearance

---@return table|false
function Clothing.FetchSavedAppearance()
    if savedAppearance == nil then
        savedAppearance = lib.callback.await(lib.CALLBACK.GET_APPEARANCE)
    end
    return savedAppearance
end

---@param appearance PlayerAppearance
function Clothing.CacheSavedAppearance(appearance)
    savedAppearance = appearance
end

---the cache polls every 100ms and lags behind a model swap, so read the ped directly
---@param timeoutMs number|nil
---@return boolean
local function awaitFreemodePed(timeoutMs)
    local timeout = GetGameTimer() + (timeoutMs or 5000)
    while GetGameTimer() < timeout do
        local ped = PlayerPedId()
        if ped ~= 0 and DoesEntityExist(ped) and isFreemodeModel(GetEntityModel(ped)) then
            return true
        end
        Wait(50)
    end

    return false
end

---@param outfit GameOutfit
local function applyOutfit(outfit)
    local playerPed = PlayerPedId()

    for componentId, variation in pairs(outfit.components or {}) do
        if type(variation) == 'table' and variation.collection == nil then
            variation = Clothing.GetComponentFromGlobal(componentId, variation.drawable, variation.texture, 0, playerPed)
        end
        Clothing.ApplyComponent(playerPed, componentId, variation --[[@as ClothingComponentInput]])
    end

    for propId, variation in pairs(outfit.props or {}) do
        if type(variation) == 'table' and variation.collection == nil then
            variation = Clothing.GetPropFromGlobal(propId, variation.drawable, variation.texture, playerPed)
        end
        Clothing.ApplyProp(playerPed, propId, variation --[[@as ClothingPropInput]])
    end
end

local applyId = 0

---@param waitForFreemode boolean|nil
local function dress(waitForFreemode)
    applyId += 1
    local id = applyId

    if waitForFreemode then
        awaitFreemodePed(5000)
    end

    local rawAppearance = Clothing.FetchSavedAppearance()
    -- may run right after awaitFreemodePed, before the cache catches up
    local playerPed = PlayerPedId()
    if id ~= applyId or not isFreemodeModel(GetEntityModel(playerPed)) then return end

    Clothing.ApplyAppearance(Clothing.NormalizeAppearance(rawAppearance, playerPed), playerPed)

    local outfit = lib.cache.outfit
    if outfit then
        applyOutfit(outfit)
    end
end

lib.onCache('spawned', function(spawned)
    if not spawned or not isFreemodeModel(GetEntityModel(lib.cache.ped)) then return end
    dress(true)
end)

lib.onCache('outfit', function(outfit)
    if not lib.cache.spawned or not isFreemodeModel(GetEntityModel(lib.cache.ped)) then return end
    if outfit then
        applyOutfit(outfit)
    else
        dress(false)
    end
end)

RegisterCommand('outfitdump', function()
    local playerPed = lib.cache.ped
    local lines = { '{', '    components = {' }

    for _, componentId in pairs(Clothing.BodyComponents) do
        local v = Clothing.GetCurrentComponent(componentId, playerPed)
        lines[#lines + 1] = ("        [%d] = { collection = '%s', drawable = %d, texture = %d },"):format(componentId, v.collection, v.drawable, v.texture)
    end

    lines[#lines + 1] = '    },'
    lines[#lines + 1] = '    props = {'

    for _, propId in pairs(Clothing.PropSlots) do
        local v = Clothing.GetCurrentProp(propId, playerPed)
        lines[#lines + 1] = ("        [%d] = { collection = '%s', drawable = %d, texture = %d },"):format(propId, v.collection, v.drawable, v.texture)
    end

    lines[#lines + 1] = '    },'
    lines[#lines + 1] = '}'
    print(table.concat(lines, '\n'))
end, false)
