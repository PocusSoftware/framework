---@class RecoilState
---@field enabled boolean
local recoil = {
    enabled = true,
}

---@class RadioAnimationState
---@field animDict string
---@field animName string
---@field isPlaying boolean
local RadioAnimation = {
    animDict = 'anim@cop_mic_pose_002',
    animName = 'cop_mic_pose_002_intro',
    isPlaying = false,
}

local Settings = {}

---@param dict string Animation dictionary name
local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return end

    RequestAnimDict(dict)
    local timeout = 0
    while not HasAnimDictLoaded(dict) and timeout < 100 do
        Wait(10)
        timeout = timeout + 1
    end
end

local function stopRadioAnimation()
    if IsEntityPlayingAnim(cache.ped, RadioAnimation.animDict, RadioAnimation.animName, 3) then
        StopAnimTask(cache.ped, RadioAnimation.animDict, RadioAnimation.animName, 1.0)
    end
    RadioAnimation.isPlaying = false
end

local function playRadioAnimation()
    loadAnimDict(RadioAnimation.animDict)
    RadioAnimation.isPlaying = true
end

local function toggleRadioAnimation()
    if RadioAnimation.isPlaying then
        stopRadioAnimation()
    else
        playRadioAnimation()
    end
end

---Animation loop thread
CreateThread(function()
    while true do
        Wait(0)
        if RadioAnimation.isPlaying then
            if not IsEntityPlayingAnim(cache.ped, RadioAnimation.animDict, RadioAnimation.animName, 3) then
                TaskPlayAnim(cache.ped, RadioAnimation.animDict, RadioAnimation.animName, 8.0, -8.0, -1, 1, 0, false, false, false)
            end
        end
    end
end)

local function toggleRecoil()
    recoil.enabled = not recoil.enabled
    TriggerEvent('settings:recoilToggled', recoil.enabled)
    lib.notify({
        title = 'Recoil',
        description = recoil.enabled and 'Enabled' or 'Disabled',
        type = 'success',
    })
end

function Settings.openMenu()
    local menu = {
        {
            title = 'Settings',
            onSelect = function() end,
            icon = 'fas fa-sliders-h',
            disabled = true,
        },
        {
            title = 'Recoil',
            description = recoil.enabled and 'Enabled' or 'Disabled',
            icon = 'fas fa-gun',
            onSelect = function()
                toggleRecoil()
                Wait(100)
                Settings.openMenu()
            end,
        },
        {
            title = 'Radio Animation',
            description = 'Press F to toggle Radio animation',
            icon = 'fas fa-music',
            onSelect = function() end,
        },
    }

    lib.registerContext({
        id = 'settings_menu',
        title = 'Settings',
        options = menu,
        onExit = function()
            return true
        end,
    })

    lib.showContext('settings_menu')
end

lib.addKeybind({
    name = 'radio_animation',
    description = 'Toggle Radio animation',
    defaultKey = 'F',
    onPressed = function()
        toggleRadioAnimation()
    end,
})

lib.addKeybind({
    name = 'open_settings',
    description = 'Open settings menu',
    defaultKey = 'F3',
    onPressed = function()
        print('Opening settings menu')
        Settings.openMenu()
    end,
})

exports('isRecoilEnabled', function()
    return recoil.enabled
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        recoil.enabled = true
    end
end)
