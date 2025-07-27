local isInClothingMenu = false
local originalPosition = nil
local originalBucket = nil
local clothingCamera = nil

-- Import all individual clothing menus
local hairStylesMenu = require('client.clothing.hair')
local torsoClothingMenu = require('client.clothing.torso')
local legsClothingMenu = require('client.clothing.legs')
local shoesClothingMenu = require('client.clothing.shoes')
local topsClothingMenu = require('client.clothing.tops')
local undershirtClothingMenu = require('client.clothing.undershirt')
local hatsClothingMenu = require('client.clothing.hats')
local glassesClothingMenu = require('client.clothing.glasses')
local earsClothingMenu = require('client.clothing.ears')
local watchesClothingMenu = require('client.clothing.watches')
local braceletsClothingMenu = require('client.clothing.bracelets')

local function ShowMenu(menuData, cb)
    lib.registerMenu(menuData, cb)
    lib.showMenu(menuData.id)
end

local function createClothingCamera(heightOffset)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    -- Default height offset if not specified
    heightOffset = heightOffset or 0.5

    -- Get position in front of the player with custom height
    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 2.0,
        heightOffset)

    clothingCamera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(clothingCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(clothingCamera, coords.x, coords.y, coords.z + heightOffset)
    SetCamActive(clothingCamera, true)
    RenderScriptCams(true, false, 0, true, false)
end

local function updateCameraPosition(heightOffset)
    if not clothingCamera then return end

    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)

    -- Default height offset if not specified
    heightOffset = heightOffset or 0.5

    -- Get position in front of the player with custom height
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

local function enterClothingMode()
    local playerPed = PlayerPedId()
    originalPosition = vec3(963.8196, -3076.0552, 340.2901 - 1)
    originalBucket = 0
    TriggerServerEvent('enty_framework:server:setBucket',
        cache.serverId + 10)
    SetEntityCoords(playerPed, 963.8196, -3076.0552, 340.2901 - 1, false, false,
        false, true)
    SetEntityHeading(playerPed, 180.0)

    -- Set player alpha to 255 and freeze movement
    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, true)
    SetPlayerControl(PlayerId(), false, 0)

    createClothingCamera(0.5) -- Default height for main menu
    isInClothingMenu = true
end

local function exitClothingMode()
    local playerPed = PlayerPedId()

    destroyClothingCamera()

    -- Restore player movement and alpha
    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(PlayerId(), true, 0)

    -- Return to original position
    if originalPosition then
        SetEntityCoords(playerPed, originalPosition.x, originalPosition.y,
            originalPosition.z, false, false, false, true)
    end

    TriggerServerEvent('enty_framework:server:setBucket', 1)
    isInClothingMenu = false
    originalPosition = nil
    originalBucket = nil
end

local function saveAppearance()
    local playerPed = PlayerPedId()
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

    TriggerServerEvent('enty_framework:saveAppearance', appearance)
end

local function mainClothingMenu()
    local data = {
        id = 'main_clothing_menu',
        title = 'Clothing Menu',
        position = 'top-left',
        onClose = function(keyPressed)
            print('Main clothing menu closed')
            if keyPressed then
                print(('Pressed %s to close the main clothing menu'):format(
                    keyPressed))
            end
            exitClothingMode()
        end,
        onSelected = function(selected, scrollIndex, args)
            print(('Main clothing menu selected: %s'):format(selected))
        end,
        options = {
            {
                label = 'Hair',
                description = 'Customize your hair style and color',
            },
            {
                label = 'Torso',
                description = 'Customize your torso clothing',
            },
            {
                label = 'Legs',
                description = 'Customize your legs clothing',
            },
            {
                label = 'Shoes',
                description = 'Customize your shoes',
            },
            {
                label = 'Tops',
                description = 'Customize your tops',
            },
            {
                label = 'Undershirt',
                description = 'Customize your undershirt',
            },
            {
                label = 'Hats',
                description = 'Customize your hats',
            },
            {
                label = 'Glasses',
                description = 'Customize your glasses',
            },
            {
                label = 'Ears',
                description = 'Customize your ear accessories',
            },
            {
                label = 'Watches',
                description = 'Customize your watches',
            },
            {
                label = 'Bracelets',
                description = 'Customize your bracelets',
            },
            {
                label = 'Save Appearance',
                description = 'Save your current appearance',
            },
            {
                label = 'Exit',
                description = 'Exit clothing menu and return to game',
            },
        },
    }
    return data
end

local function openMainMenu()
    -- Reset camera to default position for main menu
    updateCameraPosition(0.5)

    ShowMenu(mainClothingMenu(), function(selected)
        if selected == 1 then
            -- Hair menu - camera at head level
            updateCameraPosition(0.8)
            local hairMenu = hairStylesMenu()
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
            -- Torso menu - default position
            updateCameraPosition(0.5)
            local torsoMenu = torsoClothingMenu()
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
            -- Legs menu - camera lower
            updateCameraPosition(0.2)
            local legsMenu = legsClothingMenu()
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
            -- Shoes menu - camera at feet level
            updateCameraPosition(-0.1)
            local shoesMenu = shoesClothingMenu()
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
            -- Tops menu - default position
            updateCameraPosition(0.5)
            local topsMenu = topsClothingMenu()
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
            -- Undershirt menu - default position
            updateCameraPosition(0.5)
            local undershirtMenu = undershirtClothingMenu()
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
            -- Hats menu - camera at head level
            updateCameraPosition(0.8)
            local hatsMenu = hatsClothingMenu()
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
            -- Glasses menu - camera at head level
            updateCameraPosition(0.8)
            local glassesMenu = glassesClothingMenu()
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
            -- Ears menu - camera at head level
            updateCameraPosition(0.8)
            local earsMenu = earsClothingMenu()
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
            -- Watches menu - camera at arm level
            updateCameraPosition(0.3)
            local watchesMenu = watchesClothingMenu()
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
            -- Bracelets menu - camera at arm level
            updateCameraPosition(0.3)
            local braceletsMenu = braceletsClothingMenu()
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

RegisterKeyMapping('clothing', 'Open Clothing Menu', 'keyboard', 'F7')
