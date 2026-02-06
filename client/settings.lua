---@class RecoilState
---@field enabled boolean
local recoil = {
    enabled = true,
}

---@class RadioAnimationState
---@field animDict string
---@field animName string
---@field isPlaying boolean
local radioAnimation = {
    animDict = 'anim@cop_mic_pose_002',
    animName = 'cop_mic_pose_002_intro',
    isPlaying = false,
}

---@param dict string Animation dictionary name
---@return boolean success Whether the dictionary loaded successfully
local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return true end

    RequestAnimDict(dict)
    local timeout = 0
    while not HasAnimDictLoaded(dict) and timeout < 100 do
        Wait(10)
        timeout = timeout + 1
    end

    return HasAnimDictLoaded(dict)
end

local function stopRadioAnimation()
    radioAnimation.isPlaying = false

    if not IsEntityPlayingAnim(cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then return end

    StopAnimTask(cache.ped, radioAnimation.animDict, radioAnimation.animName, 1.0)
end

local function playRadioAnimation()
    if not loadAnimDict(radioAnimation.animDict) then
        lib.notify({ title = 'Radio Animation', description = 'Failed to load animation', type = 'error' })
        return
    end

    radioAnimation.isPlaying = true
    TaskPlayAnim(cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 1, 0, false, false, false)
end

local function toggleRadioAnimation()
    if radioAnimation.isPlaying then
        stopRadioAnimation()
    else
        playRadioAnimation()
    end
end

--- Animation loop thread: re-applies the animation if it gets interrupted while enabled
CreateThread(function()
    while true do
        if radioAnimation.isPlaying then
            if not IsEntityPlayingAnim(cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then
                TaskPlayAnim(cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 1, 0, false, false, false)
            end
            Wait(200)
        else
            Wait(500)
        end
    end
end)

local function toggleRecoil()
    recoil.enabled = not recoil.enabled
    TriggerServerEvent('enty_framework:server:recoilToggled', recoil.enabled)
    lib.notify({
        title = 'Recoil',
        description = recoil.enabled and 'Enabled' or 'Disabled',
        type = 'success',
    })
end

local function openMenu()
    lib.registerContext({
        id = 'settings_menu',
        title = 'Settings',
        options = {
            {
                title = 'Recoil',
                description = recoil.enabled and 'Enabled' or 'Disabled',
                icon = 'fas fa-gun',
                onSelect = function()
                    toggleRecoil()
                    Wait(100)
                    openMenu()
                end,
            },
            {
                title = 'Radio Animation',
                description = radioAnimation.isPlaying and 'Playing — click or press F to stop' or 'Stopped — click or press F to play',
                icon = 'fas fa-music',
                onSelect = function()
                    toggleRadioAnimation()
                    Wait(100)
                    openMenu()
                end,
            },
        },
    })

    lib.showContext('settings_menu')
end

Settings.openMenu = openMenu

lib.addKeybind({
    name = 'radio_animation',
    description = 'Toggle Radio animation',
    defaultKey = 'F',
    onPressed = toggleRadioAnimation,
})

lib.addKeybind({
    name = 'open_settings',
    description = 'Open settings menu',
    defaultKey = 'F3',
    onPressed = openMenu,
})

---@return boolean
exports('isRecoilEnabled', function()
    return recoil.enabled
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    recoil.enabled = true
    stopRadioAnimation()
end)
