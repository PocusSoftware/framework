local dbFunctions = lib.require('server.database.functions')
local dbServer = lib.require('server.database.server')

AddEventHandler('playerJoining', function(source)
    local src = source
    if not dbFunctions.GetPermanentIdNoAutoInsert(src) then
        dbFunctions.CreatePermanentId(src)
        dbServer.CreatePlayerSkills(src)
        print('Player ' ..
            src ..
            ' has been assigned a permanent ID: ' .. dbFunctions.GetPermanentId(src))
    end
end)

local function LoadBasePlatform()
    local hash = Config.Safezone.modelHash
    local x, y, z = Config.Safezone.coords.x, Config.Safezone.coords.y, Config.Safezone.coords.z
    CreateObjectNoOffset(hash, x, y, z, false, true, false)
    print('Base platform loaded at safezone coordinates.')
end

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    LoadBasePlatform()
end)

local PED_FLAG = {
    DIES_INSTANTLY_WHEN_SWIMMING = 5,
    FORCE_DIE_IN_CAR = 28,
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    CAN_LOSE_PROPS_ON_DAMAGE = 228,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    PED_FLAG_BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
}

RegisterNetEvent('enty_framework:server:playerSpawned', function()
    local src = source
    local ped = GetPlayerPed(src)
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
    for i = 1, #PED_FLAG do
        local flag = PED_FLAG[i]
        SetPedConfigFlag(ped, flag, true)
    end
end)
