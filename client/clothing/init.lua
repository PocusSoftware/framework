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

---@param raw unknown
---@return PlayerAppearance
local function normalizeAppearance(raw)
    return Clothing.NormalizeAppearance(raw, PlayerPedId())
end

---@param appearance PlayerAppearance
local function applyAppearance(appearance)
    local playerPed = PlayerPedId()
    Clothing.ApplyAppearance(appearance, playerPed)
end

---@param waitForFreemode boolean|nil
local function requestAndApplyAppearance(waitForFreemode)
    if waitForFreemode then
        awaitFreemodePed(5000)
    end

    local rawAppearance = lib.callback.await('pocus_framework:server:getAppearance')
    local appearance = normalizeAppearance(rawAppearance)
    applyAppearance(appearance)
end

CreateThread(function()
    requestAndApplyAppearance(true)
end)

RegisterNetEvent('pocus_framework:client:playerSpawned', function()
    local invoking = GetInvokingResource()
    if invoking and invoking ~= cache.resource then return end
    requestAndApplyAppearance(true)
end)
