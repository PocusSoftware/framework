local lastTime = {}
local dbFunctions = lib.require('server.database.functions')

function SetCooldown(src, name, duration)
    local currentTime = os.time()
    lastTime[src] = lastTime[src] or {}
    if lastTime[src][name] and (currentTime - lastTime[src][name]) < duration then
        TriggerClientEvent('ox_lib:notify', src,
            {
                type = 'error',
                description = 'You must wait ' ..
                  duration .. ' seconds before doing that again.',
            })
        return false
    end
    lastTime[src][name] = currentTime
    return true
end

function RemoveChars(string, charset)
    if not charset or charset == '' then charset = '!@#$%^&*()_+=-~<>' end
    local result = ''
    for i = 1, #string do
        local char = string:sub(i, i)
        local found = false
        for j = 1, #charset do
            if char == charset:sub(j, j) then
                found = true
                break
            end
        end
        if not found then
            result = result .. char
        end
    end
    return result
end

function SanitizeString(inputString, charset)
    if not charset or charset == '' then
        charset =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    end
    local result = ''
    for i = 1, #inputString do
        local char = inputString:sub(i, i)
        if string.find(charset, char, 1, true) then
            result = result .. char
        end
    end
    return result
end

local random = math.random
function GenerateUUID()
    local template = 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'
    return string.gsub(template, '[xy]', function(c)
        local v = (c == 'x') and random(0, 0xf) or random(8, 0xb)
        return string.format('%x', v)
    end)
end

function GetLicense(source)
    return GetPlayerIdentifierByType(source, 'license')
end

lib.callback.register('enty_framework:server:GetPlayers', function(_, playerIds)
    local players = {}
    local allPlayers = playerIds or GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]

        players[playerId] = dbFunctions.GetPermanentId(playerId)
    end
    return players
end)
