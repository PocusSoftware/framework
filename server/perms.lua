-- add_ace group.admin Commands allow
-- add_principal identifier.fivem:YourIdentifier group.admin

RegisterCommand('setgroup', function(source, args, _)
    if not source == 0 then return end

    local targetId = tonumber(args[1])
    local group = args[2]
    if not targetId or not group then
        print('Usage: setgroup [playerId] [group]')
        return
    end

    local targetIdentifier = GetPlayerIdentifiers(targetId)[1]
    if not targetIdentifier then
        print('Player not found')
        return
    end
    ExecuteCommand(('add_principal identifier.fivem:%s group.%s'):format(targetIdentifier, group))
    print(('Set player %d to group %s'):format(targetId, group))
end, false)
