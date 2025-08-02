local lastTime = {}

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

function CreatePermanentId(source)
    local license = GetLicense(source)
    if not license then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        {
            license,
        })
    if not data or not data[1] then
        MySQL.insert('INSERT INTO users (license) VALUES (?)',
            {
                license,
            })
        return nil
    end
    return data[1].permanent_id

    --     [script:enty_framewor] SCRIPT ERROR: @enty_framework/server/functions.lua:79: attempt to index a nil value (field 'integer index')
    -- [script:enty_framewor] > rawQuery (@oxmysql/dist/build.js:26512)
    -- [script:enty_framewor] > processTicksAndRejections (node:internal/process/task_queues:96)
end

function GetPermanentId(source)
    local id = GetLicense(source)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then
        return CreatePermanentId(source)
    end
    return data[1].permanent_id
end

function GetPermanentIdNoAutoInsert(source)
    local id = GetLicense(source)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then return false end
    return data[1].permanent_id
end

function GetSourceFromPermanentId(id)
    local data = MySQL.query.await('SELECT * FROM users WHERE permanent_id = ?',
        { id })
    if not data then return end
    local source = GetPlayerByIdentifier(data.license)
    return source
end

lib.callback.register('enty_framework:server:GetPlayers', function(source)
    local players = {}
    local allPlayers = GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]
        local data = {
            id = playerId,
            ped = NetworkGetNetworkIdFromEntity(GetPlayerPed(playerId)),
            permId = GetPermanentId(playerId),
        }
        players[#players + 1] = data
    end
    return players
end)
