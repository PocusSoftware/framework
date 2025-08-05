local playerWeapons = {}

local function getWeaponByHash(hash)
    for i = 1, #playerWeapons do
        if playerWeapons[i].hash == hash then return playerWeapons[i] end
    end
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

local function getComponentName(hash)
    return WeaponComponentHashNames[hash] or tostring(hash)
end

local function notify(title, desc, type)
    lib.notify({ title = title, description = desc, type = type })
end

local function openWeaponShop()
    lib.callback('enty_framework:getWeaponShop', false, function(weapons)
        if not weapons then
            print('Error: No weapons data received from server')
            return
        end

        print('Received weapons data:', json.encode(weapons))

        local opts = {}
        for i = 1, #weapons do
            local w = weapons[i]
            if w.owned then
                table.insert(opts, {
                    title = w.label,
                    description = 'OWNED - Click to manage attachments',
                    onSelect = function()
                        print('Opening attachments for:', w.label)
                        OpenWeaponAttachments(w)
                    end,
                })
            else
                table.insert(opts, {
                    title = w.label,
                    description = ('Price: $%s'):format(w.price),
                    onSelect = function()
                        print('Attempting to purchase weapon:', w.label, 'Hash:',
                            w.hash, 'Price:', w.price)
                        PurchaseWeapon(w.hash, w.price, w.label)
                    end,
                })
            end
        end

        print('Created', #opts, 'weapon shop options')

        lib.registerContext({
            id = 'weapon_shop',
            title = 'Weapon Shop',
            options = opts,
        })
        lib.showContext('weapon_shop')
    end)
end

RegisterCommand('weaponshop', openWeaponShop, false)
RegisterKeyMapping('weaponshop', 'Open Weapon Shop', 'keyboard', 'F6')

function OpenWeaponAttachments(weapon)
    local wData = getWeaponByHash(weapon.hash)
    if not wData then return end
    local opts = {
        {
            title = 'Go Back',
            description = 'Return to weapon shop',
            onSelect = openWeaponShop,
        },
    }
    for attType, attData in pairs(getWeaponAttachments(weapon.hash)) do
        local cur = wData.attachments[attType] or -1
        local values = { { label = 'None', value = -1 } }
        for i = 1, #attData do
            local att = attData[i]
            local isOwned = wData.ownedAttachments and
                wData.ownedAttachments[attType] and
                wData.ownedAttachments[attType][tostring(att.hash)]

            values[#values + 1] = {
                label = att.label,
                value = att.hash,
                price = isOwned and 0 or att.price,
                owned = isOwned,
            }
        end
        opts[#opts + 1] = {
            title = attType:gsub('^%l', string.upper),
            description = 'Select attachment',
            onSelect = function()
                OpenAttachmentSelector(weapon.hash, attType, values, cur)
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

function OpenAttachmentSelector(weaponHash, attType, values, curVal)
    local opts = {
        {
            title = 'Go Back',
            description = 'Return to attachments',
            onSelect = function()
                local w = getWeaponByHash(weaponHash)
                if w then
                    OpenWeaponAttachments({
                        hash = weaponHash,
                        label = getWeaponLabel(weaponHash),
                    })
                end
            end,
        },
    }
    for i = 1, #values do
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

        opts[#opts + 1] = {
            title = v.label,
            description = desc,
            onSelect = function()
                if v.price and v.price > 0 and not sel and not v.owned then
                    PurchaseAttachment(weaponHash, attType, v.value, v.price,
                        v.label)
                else
                    UpdateWeaponAttachment(weaponHash, attType, v.value)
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

function UpdateWeaponAttachment(weaponHash, attType, attHash)
    local wData = getWeaponByHash(weaponHash)
    if not wData then return end
    wData.attachments[attType] = attHash
    lib.callback('enty_framework:updateWeaponAttachments', false,
        function(
            success)
            if success then
                HandleWeaponStorageChange(weaponHash)
                notify('Weapon Attachments', 'Attachment updated successfully',
                    'success')
            end
        end, weaponHash, wData.attachments)
end

function PurchaseWeapon(hash, price, label)
    print('PurchaseWeapon called with:', 'hash:', hash, 'price:', price, 'label:',
        label)

    lib.callback('enty_framework:purchaseWeapon', false, function(success)
        print('Purchase weapon callback result:', success)

        if success then
            LoadPlayerWeapons()
            SetTimeout(100, function()
                openWeaponShop()
            end)
        else
            notify('Weapon Shop',
                'Failed to purchase weapon. Check your money or server logs.',
                'error')
        end
    end, hash)
end

function PurchaseAttachment(hash, attType, attHash, price, label)
    lib.callback('enty_framework:purchaseAttachment', false, function(success)
        if success then
            notify('Weapon Attachments',
                ('Purchased %s for $%s'):format(label, price), 'success')
            LoadPlayerWeapons()
        end
    end, hash, attType, attHash, price)
end

function GiveWeaponToPlayer(hash, ammo)
    GiveWeaponToPed(cache.ped,
        math.floor(joaat(hash)), ammo or 255, false, true)
end

function RemoveWeaponFromPlayer(hash)
    RemoveWeaponFromPed(cache.ped, hash)
end

function LoadAllWeapons()
    for i = 1, #playerWeapons do
        local w = playerWeapons[i]
        GiveWeaponToPlayer(w.hash, w.ammo)
    end
end

function LoadPlayerWeapons()
    lib.callback('enty_framework:getPlayerWeapons', false, function(weapons)
        playerWeapons = weapons or {}

        for i = 1, #playerWeapons do
            if not playerWeapons[i].ownedAttachments then
                playerWeapons[i].ownedAttachments = {}
            end
        end

        LoadAllWeapons()
    end)
end

function ApplyWeaponAttachments(weaponHash, attachments)
    local ped = cache.ped
    local weaponHashNum = math.floor(joaat(weaponHash))

    print('=== Applying attachments ===')
    print('Weapon:', weaponHash, 'Hash Num:', weaponHashNum)
    print('Player has weapon:', HasPedGotWeapon(ped, weaponHashNum, false))
    print('Attachments data:', json.encode(attachments))

    local weaponAttachments = getWeaponAttachments(weaponHash)
    for attachmentType, attachmentData in pairs(weaponAttachments) do
        for _, attachment in pairs(attachmentData) do
            local componentHash = attachment
                .hash
            if HasPedGotWeaponComponent(ped, weaponHashNum, componentHash) then
                RemoveWeaponComponentFromPed(ped, weaponHashNum, componentHash)
                print('Removed existing component:', attachment.label, 'hash:',
                    componentHash)
            end
        end
    end

    for attachmentType, attachmentHash in pairs(attachments) do
        if attachmentHash and attachmentHash ~= -1 then
            local componentHash

            if type(attachmentHash) == 'string' then
                componentHash = math.floor(joaat(attachmentHash))
            else
                componentHash = math.floor(attachmentHash)
            end

            print('Processing:', attachmentType, 'with hash:', componentHash,
                'type:', type(attachmentHash))

            if DoesWeaponTakeWeaponComponent(weaponHashNum, componentHash) then
                local success = GiveWeaponComponentToPed(ped, weaponHashNum,
                    componentHash)
                local hasComponent = HasPedGotWeaponComponent(ped, weaponHashNum,
                    componentHash)
                print('Applied attachment:', attachmentType, 'success:', success,
                    'hasComponent after:', hasComponent)
            else
                print('Weapon does not accept attachment:', attachmentType,
                    'hash:', componentHash)
            end
        end
    end
end

function ApplyAttachmentsOnEquip(weaponHash)
    local weaponData = getWeaponByHash(weaponHash)
    if weaponData and weaponData.attachments then
        SetTimeout(50,
            function() ApplyWeaponAttachments(weaponHash, weaponData.attachments) end)
    end
end

function HandleWeaponStorageChange(weaponHash)
    local ped, curW, wHashNum = cache.ped,
        GetSelectedPedWeapon(cache.ped), math.floor(joaat(weaponHash))
    if curW == wHashNum then
        local weaponData = getWeaponByHash(weaponHash)
        if weaponData then
            RemoveWeaponFromPed(ped, weaponHash)
            GiveWeaponToPed(ped, wHashNum, weaponData.ammo or 255, false, true)
            ApplyAttachmentsOnEquip(weaponHash)
        end
    end
end

RegisterNetEvent('enty_framework:client:weaponAdded', function(hash, ammo, atts)
    local weapon = getWeaponByHash(hash)
    if weapon then
        weapon.ammo = ammo
        if atts then weapon.attachments = atts end
    else
        playerWeapons[#playerWeapons + 1] = {
            hash = hash,
            ammo = ammo,
            attachments = atts or {},
            ownedAttachments = {},
            owned = true,
        }
        GiveWeaponToPlayer(hash, ammo)
    end
end)

RegisterNetEvent('enty_framework:client:weaponRemoved', function(hash)
    for i = 1, #playerWeapons do
        local weapon = playerWeapons[i]
        if weapon.hash == hash then
            table.remove(playerWeapons, i)
            RemoveWeaponFromPlayer(hash)
            break
        end
    end
end)

RegisterNetEvent('enty_framework:client:weaponAttachmentsUpdated',
    function(
        hash,
        atts,
        ownedAtts)
        for i = 1, #playerWeapons do
            local weapon = playerWeapons[i]
            if weapon.hash == hash then
                weapon.attachments = atts
                if ownedAtts then
                    weapon.ownedAttachments = ownedAtts
                end
                HandleWeaponStorageChange(hash)
                break
            end
        end
    end)

RegisterNetEvent('enty_framework:client:receiveWeapons', function(weapons)
    playerWeapons = weapons or {}

    for i = 1, #playerWeapons do
        if not playerWeapons[i].ownedAttachments then
            playerWeapons[i].ownedAttachments = {}
        end
    end

    LoadAllWeapons()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == cache.resource then
        Wait(1000)
        LoadPlayerWeapons()
    end
end)

CreateThread(function()
    Wait(1000)
    LoadPlayerWeapons()
    LoadAllWeapons()
end)
RegisterNetEvent('enty_framework:playerDead', function() LoadAllWeapons() end)

lib.onCache('weapon', function(weaponHash)
    if not weaponHash then return end
    for i = 1, #playerWeapons do
        local weapon = playerWeapons[i]
        if math.floor(joaat(weapon.hash)) == weaponHash then
            ApplyAttachmentsOnEquip(weapon.hash)
            break
        end
    end
end)
