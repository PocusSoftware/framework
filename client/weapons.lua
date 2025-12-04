local playerWeapons = {}

local function getWeaponByHash(hash)
    return playerWeapons[hash]
end

local function getWeaponLabel(hash)
    for i = 1, #Config.WeaponShop.weapons do
        local w = Config.WeaponShop.weapons[i]
        if w.hash == hash then return w.label end
    end
    return hash
end

local function getWeaponAttachments(hash)
    return Config.WeaponAttachments[hash] or {}
end

local function notify(title, desc, type)
    lib.notify({ title = title, description = desc, type = type })
end

local function applyWeaponAttachments(weaponHash, attachments)
    local ped = cache.ped
    local weaponHashNum = math.floor(joaat(weaponHash))
    if not HasPedGotWeapon(ped, weaponHashNum, false) then return end

    local weaponAttachments = getWeaponAttachments(weaponHash)
    for _, attachmentData in pairs(weaponAttachments) do
        for _, attachment in pairs(attachmentData) do
            local componentHash = attachment.hash
            if HasPedGotWeaponComponent(ped, weaponHashNum, componentHash) then
                RemoveWeaponComponentFromPed(ped, weaponHashNum, componentHash)
            end
        end
    end

    for _, attachmentHash in pairs(attachments) do
        if attachmentHash and attachmentHash ~= -1 then
            local componentHash = type(attachmentHash) == 'string' and
              math.floor(joaat(attachmentHash)) or math.floor(attachmentHash)
            if DoesWeaponTakeWeaponComponent(weaponHashNum, componentHash) then
                GiveWeaponComponentToPed(ped, weaponHashNum, componentHash)
            end
        end
    end
end

local function handleAttachmentUpdate(weaponHash)
    local ped = cache.ped
    local curW = GetSelectedPedWeapon(ped)
    local wHashNum = math.floor(joaat(weaponHash))
    if curW == wHashNum then
        local weaponData = getWeaponByHash(weaponHash)
        if weaponData and weaponData.attachments then
            SetTimeout(50,
                function() applyWeaponAttachments(weaponHash, weaponData.attachments) end)
        end
    end
end

local updateWeaponAttachment
local purchaseWeapon
local purchaseAttachment
local openWeaponShop
local openWeaponAttachments
local openAttachmentSelector

openWeaponShop = function()
    local opts = {}
    local optsSize = 0
    for i = 1, #Config.WeaponShop.weapons do
        local w = Config.WeaponShop.weapons[i]
        if playerWeapons[w.hash] then
            optsSize = optsSize + 1
            opts[optsSize] = {
                title = w.label,
                description = 'OWNED - Click to manage attachments',
                onSelect = function() openWeaponAttachments(w) end,
            }
        else
            optsSize = optsSize + 1
            opts[optsSize] = {
                title = w.label,
                description = ('Price: $%s'):format(w.price),
                onSelect = function() purchaseWeapon(w.hash) end,
            }
        end
    end

    lib.registerContext({
        id = 'weapon_shop',
        title = 'Weapon Shop',
        options = opts,
    })
    lib.showContext('weapon_shop')
end

openWeaponAttachments = function(weapon)
    local wData = getWeaponByHash(weapon.hash)
    if not wData then return end
    local opts = {
        {
            title = 'Go Back',
            description = 'Return to weapon shop',
            onSelect = openWeaponShop,
        },
    }
    local optsSize = 1
    for attType, attData in pairs(getWeaponAttachments(weapon.hash)) do
        local cur = wData.attachments[attType] or -1
        local values = { { label = 'None', value = -1 } }
        local valuesSize = 1
        for i = 1, #attData do
            local att = attData[i]
            local isOwned = wData.ownedAttachments and
              wData.ownedAttachments[attType] and
              wData.ownedAttachments[attType][tostring(att.hash)]

            valuesSize = valuesSize + 1
            values[valuesSize] = {
                label = att.label,
                value = att.hash,
                price = isOwned and 0 or att.price,
                owned = isOwned,
            }
        end
        optsSize = optsSize + 1
        opts[optsSize] = {
            title = attType:gsub('^%l', string.upper),
            description = 'Select attachment',
            onSelect = function()
                openAttachmentSelector(weapon.hash, attType, values, cur)
            end,
        }
    end
    lib.registerContext({
        id = 'weapon_attachments',
        title = weapon.label .. ' - Attachments',
        menu = 'weapon_shop',
        options = opts,
    })
    lib.showContext('weapon_attachments')
end

openAttachmentSelector = function(weaponHash, attType, values, curVal)
    local opts = {
        {
            title = 'Go Back',
            description = 'Return to attachments',
            onSelect = function()
                local w = getWeaponByHash(weaponHash)
                if w then
                    openWeaponAttachments({
                        hash = weaponHash,
                        label = getWeaponLabel(weaponHash),
                    })
                end
            end,
        },
    }
    local optsSize = 1
    local valuesCount = #values
    for i = 1, valuesCount do
        local v = values[i]
        local sel = v.value == curVal
        local desc

        if sel then
            desc = 'Currently equipped'
        elseif v.owned then
            desc = 'OWNED - Click to equip'
        elseif v.price and v.price > 0 then
            desc = ('Price: $%s'):format(v.price)
        else
            desc = 'Click to equip'
        end

        optsSize = optsSize + 1
        opts[optsSize] = {
            title = v.label,
            description = desc,
            onSelect = function()
                if v.price and v.price > 0 and not sel and not v.owned then
                    purchaseAttachment(weaponHash, attType, v.value, v.price, v.label)
                else
                    updateWeaponAttachment(weaponHash, attType, v.value)
                end
            end,
        }
    end
    lib.registerContext({
        id = 'attachment_selector',
        title = attType:gsub('^%l', string.upper),
        menu = 'weapon_attachments',
        options = opts,
    })
    lib.showContext('attachment_selector')
end

updateWeaponAttachment = function(weaponHash, attType, attHash)
    local wData = getWeaponByHash(weaponHash)
    if not wData then return end
    wData.attachments[attType] = attHash
    lib.callback('enty_framework:updateWeaponAttachments', false,
        function(
          success)
            if success then
                handleAttachmentUpdate(weaponHash)
                notify('Weapon Attachments', 'Attachment updated successfully',
                    'success')
            end
        end, weaponHash, wData.attachments)
end

purchaseWeapon = function(hash)
    lib.callback('enty_framework:purchaseWeapon', false, function(success)
        if success then
            SetTimeout(100, function() openWeaponShop() end)
        else
            notify('Weapon Shop', 'Failed to purchase weapon', 'error')
        end
    end, hash)
end

purchaseAttachment = function(hash, attType, attHash, price, label)
    lib.callback('enty_framework:purchaseAttachment', false, function(success)
        if success then
            notify('Weapon Attachments',
                ('Purchased %s for $%s'):format(label, price), 'success')
        end
    end, hash, attType, attHash, price)
end

RegisterNetEvent('enty_framework:client:weaponAdded', function(hash, atts)
    playerWeapons[hash] = {
        hash = hash,
        attachments = atts or {},
        ownedAttachments = {},
    }
end)

RegisterNetEvent('enty_framework:client:weaponRemoved', function(hash)
    playerWeapons[hash] = nil
end)

RegisterNetEvent('enty_framework:client:weaponAttachmentsUpdated',
    function(hash, atts, ownedAtts)
        if playerWeapons[hash] then
            playerWeapons[hash].attachments = atts
            if ownedAtts then
                playerWeapons[hash].ownedAttachments = ownedAtts
            end
            handleAttachmentUpdate(hash)
        end
    end)

RegisterNetEvent('enty_framework:client:receiveWeapons', function(weapons)
    playerWeapons = weapons or {}

    for weaponHash, weapon in pairs(playerWeapons) do
        if not weapon.ownedAttachments then
            weapon.ownedAttachments = {}
        end

        local weaponHashNum = math.floor(joaat(weaponHash))
        if not HasPedGotWeapon(cache.ped, weaponHashNum, false) then
            GiveWeaponToPed(cache.ped, weaponHashNum, 255, false, false)
        end

        if weapon.attachments then
            SetTimeout(100, function()
                applyWeaponAttachments(weaponHash, weapon.attachments)
            end)
        end
    end
end)

RegisterCommand('weaponshop', openWeaponShop, false)
RegisterKeyMapping('weaponshop', 'Open Weapon Shop', 'keyboard', 'F6')

lib.onCache('weapon', function(weaponHash)
    if not weaponHash then return end
    for hash, weapon in pairs(playerWeapons) do
        if math.floor(joaat(hash)) == weaponHash then
            SetTimeout(50,
                function() applyWeaponAttachments(hash, weapon.attachments) end)
            break
        end
    end
end)
