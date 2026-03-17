local BODY_COMPONENTS = {
    torso = 3,
    legs = 4,
    bags = 5,
    shoes = 6,
    accessories = 7,
    undershirt = 8,
    bodyArmor = 9,
    decals = 10,
    tops = 11,
}

local PROP_SLOTS = {
    hats = 0,
    glasses = 1,
    ears = 2,
    watches = 6,
    bracelets = 7,
}

---@param model number
---@return boolean
local function isFreemodeModel(model)
    return model == `mp_m_freemode_01` or model == `mp_f_freemode_01`
end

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

---@return table
local function initializeAppearance()
    local playerPed = PlayerPedId()
    local currentAppearance = {
        face = {
            shape = GetPedHeadBlendData(playerPed),
            features = {},
            overlays = {},
        },
        hair = {
            style = GetPedDrawableVariation(playerPed, 2),
            color = GetPedHairColor(playerPed),
            highlights = GetPedHairHighlightColor(playerPed),
        },
        body = {},
        props = {},
    }

    for name, id in pairs(BODY_COMPONENTS) do
        currentAppearance.body[name] = GetPedDrawableVariation(playerPed, id)
    end

    for name, id in pairs(PROP_SLOTS) do
        currentAppearance.props[name] = GetPedPropIndex(playerPed, id)
    end

    return currentAppearance
end

---@param appearance table
local function applyAppearance(appearance)
    local playerPed = PlayerPedId()
    print('Applying appearance to player:', playerPed)
    print('Appearance structure:', json.encode(appearance))

    local hair = appearance.hair
    if hair then
        print('Applying hair:', hair.style, hair.color, hair.highlights)
        if isFreemodeModel(GetEntityModel(playerPed)) then
            SetPedHeadBlendData(playerPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        end
        SetPedComponentVariation(playerPed, 2, hair.style, 0, 0)
        SetPedHairColor(playerPed, hair.color, hair.highlights)
    end

    local body = appearance.body
    if body then
        print('Applying body components...')
        for name, id in pairs(BODY_COMPONENTS) do
            local component = body[name]
            if component then
                SetPedComponentVariation(playerPed, id, component, 0, 0)
            end
        end
    end

    local props = appearance.props
    if props then
        print('Applying props...')
        for name, id in pairs(PROP_SLOTS) do
            local prop = props[name]
            if prop and prop >= 0 then
                SetPedPropIndex(playerPed, id, prop, 0, true)
            else
                ClearPedProp(playerPed, id)
            end
        end
    end

    print('Appearance application complete')
end

---@param waitForFreemode boolean|nil
local function requestAndApplyAppearance(waitForFreemode)
    if waitForFreemode then
        awaitFreemodePed(5000)
    end

    local appearance = lib.callback.await('pocus_framework:server:getAppearance')
    if not appearance then
        local currentAppearance = initializeAppearance()
        applyAppearance(currentAppearance)
    else
        applyAppearance(appearance)
    end
end

CreateThread(function()
    requestAndApplyAppearance(true)
end)

RegisterNetEvent('pocus_framework:client:playerSpawned', function()
    local invoking = GetInvokingResource()
    if invoking and invoking ~= cache.resource then return end
    requestAndApplyAppearance(true)
end)
