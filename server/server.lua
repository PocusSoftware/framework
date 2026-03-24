local dbFunctions = elib.require('server.database.functions')
local dbServer = elib.require('server.database.server')

-- add_ace group.admin command.setgroup allow
elib.addCommand('setgroup', {
    restricted = true,
    params = {
        { name = 'targetId', type = 'playerId' },
        { name = 'group', type = 'string' },
    },
}, function(_, args)
    elib.ace.setPrincipal(args.targetId, ('group.%s'):format(args.group))
    print(('Set player %d to group %s'):format(args.targetId, args.group))
end)

AddEventHandler('playerJoining', function(source)
    local src = source
    if not dbFunctions.GetPermanentIdNoAutoInsert(src) then
        dbFunctions.CreatePermanentId(src)
        dbServer.CreatePlayerSkills(src)
        local permanentId = dbFunctions.GetPermanentId(src)
        if permanentId then
            print('Player ' ..
                src ..
                ' has been assigned a permanent ID: ' .. permanentId)
        else
            print('Player ' .. src .. ' failed to get permanent ID')
        end
    end
end)

local PED_FLAG = {
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    CAN_LOSE_PROPS_ON_DAMAGE = 228,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    PED_FLAG_BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
}

RegisterNetEvent('pocus_framework:server:playerSpawned', function()
    if GetInvokingResource() then return end
    local src = source
    local ped = GetPlayerPed(src)
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
    for i = 1, #PED_FLAG do
        local flag = PED_FLAG[i]
        SetPedConfigFlag(ped, flag, true)
    end
end)
