local Config = lib.require('client.config')

local isInClothingMenu = false
local originalPosition = nil
local clothingCamera = nil
local InZone = false

local builder = lib.require('client.clothing.builder')
local hairStylesMenu = lib.require('client.clothing.hair')

---@class ClothingMenuOption
---@field label string
---@field description string

---@class ClothingMenuData
---@field id string
---@field title string
---@field position '"top-left"'|'"top-right"'|'"bottom-left"'|'"bottom-right"'
---@field onClose fun(keyPressed: string|nil)
---@field onSelected fun(selected: integer)
---@field options ClothingMenuOption[]

---@param menuData ClothingMenuData
---@param cb fun(selected: integer)
local function ShowMenu(menuData, cb)
    lib.registerMenu(menuData, cb)
    lib.showMenu(menuData.id)
end

---@param menuData ClothingMenuData|nil
---@param fallbackId string
---@param fallbackTitle string
---@return ClothingMenuData
local function ensureMenu(menuData, fallbackId, fallbackTitle)
    if menuData then return menuData end

    return {
        id = fallbackId,
        title = fallbackTitle,
        position = 'top-left',
        onClose = function() end,
        onSelected = function() end,
        options = {},
    }
end

---@param heightOffset number|nil
local function createClothingCamera(heightOffset)
    local playerPed = lib.cache.ped
    local coords = GetEntityCoords(playerPed)

    heightOffset = heightOffset or 0.5

    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 2.0,
        heightOffset)

    clothingCamera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(clothingCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(clothingCamera, coords.x, coords.y, coords.z + heightOffset)
    SetCamActive(clothingCamera, true)
    RenderScriptCams(true, false, 0, true, false)
end

---@param heightOffset number|nil
local function updateCameraPosition(heightOffset)
    if not clothingCamera then return end

    local playerPed = lib.cache.ped
    local coords = GetEntityCoords(playerPed)
    heightOffset = heightOffset or 0.5
    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 2.0,
        heightOffset)

    SetCamCoord(clothingCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(clothingCamera, coords.x, coords.y, coords.z + heightOffset)
end

local function destroyClothingCamera()
    if clothingCamera then
        SetCamActive(clothingCamera, false)
        RenderScriptCams(false, false, 0, true, false)
        DestroyCam(clothingCamera, false)
        clothingCamera = nil
    end
end

local IK_PART_HEAD <const> = 1
local IK_HEAD_LOOK_BONE <const> = 12844

local function suppressPedIdleMovement()
    local playerPed = lib.cache.ped

    CreateThread(function()
        while isInClothingMenu do
            SetIkTarget(playerPed, IK_PART_HEAD, playerPed, IK_HEAD_LOOK_BONE, 0.0, 0.0, 0.0, 0, -1, -1)
            ForcePedMotionState(playerPed, `MotionState_None`, false, 1, true)
            Wait(0)
        end
    end)
end

local function enterClothingMode()
    local playerPed = lib.cache.ped
    originalPosition = GetEntityCoords(playerPed)

    TriggerServerEvent('pocus_framework:server:setCustomBucket', lib.cache.serverId + 10)
    SetEntityCoords(playerPed, Config.ClothingMenu.coords.x, Config.ClothingMenu.coords.y, Config.ClothingMenu.coords.z, false, false, false, true)
    SetEntityHeading(playerPed, Config.ClothingMenu.coords.w)

    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, true)
    SetPlayerControl(lib.cache.playerId, false, 0)

    createClothingCamera(0.5)
    isInClothingMenu = true
    suppressPedIdleMovement()
end

local function exitClothingMode()
    local playerPed = lib.cache.ped
    destroyClothingCamera()
    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(lib.cache.playerId, true, 0)
    SetIkTarget(playerPed, IK_PART_HEAD, 0, -1, 0.0, 0.0, 0.0, 0, -1, -1)

    if originalPosition then
        SetEntityCoords(playerPed, originalPosition.x, originalPosition.y,
            originalPosition.z, false, false, false, true)
    end

    TriggerServerEvent('pocus_framework:server:setCustomBucket', 1)
    isInClothingMenu = false
    originalPosition = nil
end

local function saveAppearance()
    local playerPed = lib.cache.ped
    local appearance = {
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
            torso = GetPedDrawableVariation(playerPed, 3),
            legs = GetPedDrawableVariation(playerPed, 4),
            bags = GetPedDrawableVariation(playerPed, 5),
            shoes = GetPedDrawableVariation(playerPed, 6),
            accessories = GetPedDrawableVariation(playerPed, 7),
            undershirt = GetPedDrawableVariation(playerPed, 8),
            bodyArmor = GetPedDrawableVariation(playerPed, 9),
            decals = GetPedDrawableVariation(playerPed, 10),
            tops = GetPedDrawableVariation(playerPed, 11),
        },
        props = {
            hats = GetPedPropIndex(playerPed, 0),
            glasses = GetPedPropIndex(playerPed, 1),
            ears = GetPedPropIndex(playerPed, 2),
            watches = GetPedPropIndex(playerPed, 6),
            bracelets = GetPedPropIndex(playerPed, 7),
        },
    }

    TriggerServerEvent('pocus_framework:server:saveAppearance', appearance)
end

---@return ClothingMenuData
local function mainClothingMenu()
    local data = {
        id = 'main_clothing_menu',
        title = lib.locale('clothing.title'),
        position = 'top-left',
        onClose = function(keyPressed)
            print('Main clothing menu closed')
            if keyPressed then
                print(('Pressed %s to close the main clothing menu'):format(
                    keyPressed))
            end
            exitClothingMode()
        end,
        onSelected = function(selected)
            print(('Main clothing menu selected: %s'):format(selected))
        end,
        options = {
            {
                label = lib.locale('clothing.hair.label'),
                description = lib.locale('clothing.hair.description'),
            },
            {
                label = lib.locale('clothing.torso.label'),
                description = lib.locale('clothing.torso.description'),
            },
            {
                label = lib.locale('clothing.legs.label'),
                description = lib.locale('clothing.legs.description'),
            },
            {
                label = lib.locale('clothing.shoes.label'),
                description = lib.locale('clothing.shoes.description'),
            },
            {
                label = lib.locale('clothing.tops.label'),
                description = lib.locale('clothing.tops.description'),
            },
            {
                label = lib.locale('clothing.undershirt.label'),
                description = lib.locale('clothing.undershirt.description'),
            },
            {
                label = lib.locale('clothing.hats.label'),
                description = lib.locale('clothing.hats.description'),
            },
            {
                label = lib.locale('clothing.glasses.label'),
                description = lib.locale('clothing.glasses.description'),
            },
            {
                label = lib.locale('clothing.ears.label'),
                description = lib.locale('clothing.ears.description'),
            },
            {
                label = lib.locale('clothing.watches.label'),
                description = lib.locale('clothing.watches.description'),
            },
            {
                label = lib.locale('clothing.bracelets.label'),
                description = lib.locale('clothing.bracelets.description'),
            },
            {
                label = lib.locale('clothing.save.label'),
                description = lib.locale('clothing.save.description'),
            },
            {
                label = lib.locale('clothing.exit.label'),
                description = lib.locale('clothing.exit.description'),
            },
        },
    }
    return data
end

local function openMainMenu()
    updateCameraPosition(0.5)

    ShowMenu(mainClothingMenu(), function(selected)
        if selected == 1 then
            updateCameraPosition(0.8)
            local hairMenu = ensureMenu(hairStylesMenu(), 'hair_menu', lib.locale('clothing.hair.label'))
            hairMenu.onClose = function(keyPressed)
                print('Hair menu closed')
                if keyPressed then
                    print(('Pressed %s to close the hair menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(hairMenu, function()
                openMainMenu()
            end)
        elseif selected == 2 then
            updateCameraPosition(0.5)
            local torsoMenu = ensureMenu(builder.Components.torso(), 'torso_menu', lib.locale('clothing.torso.label'))
            torsoMenu.onClose = function(keyPressed)
                print('Torso menu closed')
                if keyPressed then
                    print(('Pressed %s to close the torso menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(torsoMenu, function()
                openMainMenu()
            end)
        elseif selected == 3 then
            updateCameraPosition(0.2)
            local legsMenu = ensureMenu(builder.Components.legs(), 'legs_menu', lib.locale('clothing.legs.label'))
            legsMenu.onClose = function(keyPressed)
                print('Legs menu closed')
                if keyPressed then
                    print(('Pressed %s to close the legs menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(legsMenu, function()
                openMainMenu()
            end)
        elseif selected == 4 then
            updateCameraPosition(-0.1)
            local shoesMenu = ensureMenu(builder.Components.shoes(), 'shoes_menu', lib.locale('clothing.shoes.label'))
            shoesMenu.onClose = function(keyPressed)
                print('Shoes menu closed')
                if keyPressed then
                    print(('Pressed %s to close the shoes menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(shoesMenu, function()
                openMainMenu()
            end)
        elseif selected == 5 then
            updateCameraPosition(0.5)
            local topsMenu = ensureMenu(builder.Components.tops(), 'tops_menu', lib.locale('clothing.tops.label'))
            topsMenu.onClose = function(keyPressed)
                print('Tops menu closed')
                if keyPressed then
                    print(('Pressed %s to close the tops menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(topsMenu, function()
                openMainMenu()
            end)
        elseif selected == 6 then
            updateCameraPosition(0.5)
            local undershirtMenu = ensureMenu(builder.Components.undershirt(), 'undershirt_menu', lib.locale('clothing.undershirt.label'))
            undershirtMenu.onClose = function(keyPressed)
                print('Undershirt menu closed')
                if keyPressed then
                    print(('Pressed %s to close the undershirt menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(undershirtMenu, function()
                openMainMenu()
            end)
        elseif selected == 7 then
            updateCameraPosition(0.8)
            local hatsMenu = ensureMenu(builder.Props.hats(), 'hats_menu', lib.locale('clothing.hats.label'))
            hatsMenu.onClose = function(keyPressed)
                print('Hats menu closed')
                if keyPressed then
                    print(('Pressed %s to close the hats menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(hatsMenu, function()
                openMainMenu()
            end)
        elseif selected == 8 then
            updateCameraPosition(0.8)
            local glassesMenu = ensureMenu(builder.Props.glasses(), 'glasses_menu', lib.locale('clothing.glasses.label'))
            glassesMenu.onClose = function(keyPressed)
                print('Glasses menu closed')
                if keyPressed then
                    print(('Pressed %s to close the glasses menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(glassesMenu, function()
                openMainMenu()
            end)
        elseif selected == 9 then
            updateCameraPosition(0.8)
            local earsMenu = ensureMenu(builder.Props.ears(), 'ears_menu', lib.locale('clothing.ears.label'))
            earsMenu.onClose = function(keyPressed)
                print('Ears menu closed')
                if keyPressed then
                    print(('Pressed %s to close the ears menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(earsMenu, function()
                openMainMenu()
            end)
        elseif selected == 10 then
            updateCameraPosition(0.3)
            local watchesMenu = ensureMenu(builder.Props.watches(), 'watches_menu', lib.locale('clothing.watches.label'))
            watchesMenu.onClose = function(keyPressed)
                print('Watches menu closed')
                if keyPressed then
                    print(('Pressed %s to close the watches menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(watchesMenu, function()
                openMainMenu()
            end)
        elseif selected == 11 then
            updateCameraPosition(0.3)
            local braceletsMenu = ensureMenu(builder.Props.bracelets(), 'bracelets_menu', lib.locale('clothing.bracelets.label'))
            braceletsMenu.onClose = function(keyPressed)
                print('Bracelets menu closed')
                if keyPressed then
                    print(('Pressed %s to close the bracelets menu'):format(
                        keyPressed))
                end
                openMainMenu()
            end
            ShowMenu(braceletsMenu, function()
                openMainMenu()
            end)
        elseif selected == 12 then
            saveAppearance()
            openMainMenu()
        elseif selected == 13 then
            exitClothingMode()
        end
    end)
end

RegisterCommand('clothing', function()
    if not InZone or IsPauseMenuActive() then return end
    if not isInClothingMenu then
        enterClothingMode()
        openMainMenu()
    end
end, false)

RegisterKeyMapping('clothing', lib.locale('keybinds.clothing'), 'keyboard', 'F7')

RegisterNetEvent('pocus_framework:client:zoneEntered', function()
    if GetInvokingResource() then return end
    InZone = true
end)

RegisterNetEvent('pocus_framework:client:zoneExited', function()
    if GetInvokingResource() then return end
    InZone = false
end)
