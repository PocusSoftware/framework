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

---@class FaceAppearance
---@field shape unknown
---@field features table<string, number>
---@field overlays table<string, number>

---@class HairAppearance
---@field style integer
---@field color integer
---@field highlights integer

---@class BodyAppearance
---@field torso integer
---@field legs integer
---@field bags integer
---@field shoes integer
---@field accessories integer
---@field undershirt integer
---@field bodyArmor integer
---@field decals integer
---@field tops integer

---@class PropAppearance
---@field hats integer
---@field glasses integer
---@field ears integer
---@field watches integer
---@field bracelets integer

---@class PlayerAppearance
---@field face FaceAppearance
---@field hair HairAppearance
---@field body BodyAppearance
---@field props PropAppearance

---@return PlayerAppearance
local function initializeAppearance()
    local playerPed = elib.cache.ped
    ---@type PlayerAppearance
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
        body = {
            torso = 0,
            legs = 0,
            bags = 0,
            shoes = 0,
            accessories = 0,
            undershirt = 0,
            bodyArmor = 0,
            decals = 0,
            tops = 0,
        },
        props = {
            hats = 0,
            glasses = 0,
            ears = 0,
            watches = 0,
            bracelets = 0,
        },
    }

    for name, id in pairs(BODY_COMPONENTS) do
        currentAppearance.body[name] = GetPedDrawableVariation(playerPed, id)
    end

    for name, id in pairs(PROP_SLOTS) do
        currentAppearance.props[name] = GetPedPropIndex(playerPed, id)
    end

    return currentAppearance
end

---@param raw unknown
---@return PlayerAppearance
local function normalizeAppearance(raw)
    local appearance = initializeAppearance()
    if type(raw) ~= 'table' then
        return appearance
    end

    local r = raw

    if type(r.hair) == 'table' then
        appearance.hair.style = math.floor(tonumber(r.hair.style) or appearance.hair.style)
        appearance.hair.color = math.floor(tonumber(r.hair.color) or appearance.hair.color)
        appearance.hair.highlights = math.floor(tonumber(r.hair.highlights) or appearance.hair.highlights)
    end

    if type(r.body) == 'table' then
        for name, _ in pairs(BODY_COMPONENTS) do
            appearance.body[name] = math.floor(tonumber(r.body[name]) or appearance.body[name])
        end
    end

    if type(r.props) == 'table' then
        for name, _ in pairs(PROP_SLOTS) do
            appearance.props[name] = math.floor(tonumber(r.props[name]) or appearance.props[name])
        end
    end

    return appearance
end

---@param appearance PlayerAppearance
local function applyAppearance(appearance)
    local playerPed = elib.cache.ped
    print('Applying appearance to player:', playerPed)
    print('Appearance structure:', json.encode(appearance))

    local hair = appearance.hair
    print('Applying hair:', hair.style, hair.color, hair.highlights)
    if isFreemodeModel(GetEntityModel(playerPed)) then
        SetPedHeadBlendData(playerPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
    end
    SetPedComponentVariation(playerPed, 2, hair.style, 0, 0)
    SetPedHairColor(playerPed, hair.color, hair.highlights)

    local body = appearance.body
    print('Applying body components...')
    for name, id in pairs(BODY_COMPONENTS) do
        local component = body[name]
        SetPedComponentVariation(playerPed, id, component, 0, 0)
    end

    local props = appearance.props
    print('Applying props...')
    for name, id in pairs(PROP_SLOTS) do
        local prop = props[name]
        if prop >= 0 then
            SetPedPropIndex(playerPed, id, prop, 0, true)
        else
            ClearPedProp(playerPed, id)
        end
    end

    print('Appearance application complete')
end

---@param waitForFreemode boolean|nil
local function requestAndApplyAppearance(waitForFreemode)
    if waitForFreemode then
        awaitFreemodePed(5000)
    end

    local rawAppearance = elib.callback.await('pocus_framework:server:getAppearance')
    local appearance = normalizeAppearance(rawAppearance)
    applyAppearance(appearance)
end

-- CreateThread(function()
--     requestAndApplyAppearance(true)
-- end)

RegisterNetEvent('pocus_framework:client:playerSpawned', function()
    local invoking = GetInvokingResource()
    if invoking and invoking ~= elib.cache.resource then return end
    requestAndApplyAppearance(true)
end)
