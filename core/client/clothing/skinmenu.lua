local Config = require('core.client.config')

local isInClothingMenu = false
local originalPosition = nil
local clothingCamera = nil

local outfitMenu = require('core.client.clothing.outfitmenu')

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

    lib.emitServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, { bucket = lib.cache.serverId + 10 })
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

    lib.emitServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, { bucket = 0 })
    isInClothingMenu = false
    originalPosition = nil
end

local function saveAppearance()
    -- A gamemode outfit is worn on top of the saved appearance and must never be saved.
    if lib.cache.outfit then return end

    local playerPed = lib.cache.ped
    local appearance = Clothing.CaptureAppearance(playerPed)

    lib.emitServer(lib.SERVER_EVENT.SAVE_APPEARANCE, { appearance = appearance })
end

RegisterCommand('clothing', function()
    -- Only in the lobby, outside of every game.
    if lib.cache.game or lib.isInputBlocked() or lib.ui.isMenuOpen() then return end
    if not isInClothingMenu then
        enterClothingMode()
        outfitMenu.open({ onSave = saveAppearance, onClose = exitClothingMode })
    end
end, false)

-- Registered here, the outfit menu file is loaded both as a client script and as a module.
RegisterCommand('outfitmenu', function()
    outfitMenu.open()
end, false)

RegisterKeyMapping('clothing', lib.locale('keybinds.clothing'), 'keyboard', 'F7')

