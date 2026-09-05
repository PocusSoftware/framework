local CreateThread = CreateThread
local Wait = Wait
local GetGameTimer = GetGameTimer
local RequestAnimDict = RequestAnimDict
local HasAnimDictLoaded = HasAnimDictLoaded
local RemoveAnimDict = RemoveAnimDict
local TaskPlayAnim = TaskPlayAnim
local ClearPedTasks = ClearPedTasks
local DisableControlAction = DisableControlAction
local IsPedDeadOrDying = IsPedDeadOrDying
local SendNUIMessage = SendNUIMessage

local lib = _G.lib

local DISABLE_CONTROLS <const> = {
    move = { 30, 31, 36 },
    sprint = { 21, 22 },
    car = { 59, 60, 63, 64, 71, 72, 75, 76 },
    combat = { 24, 25, 45, 47, 140, 141, 142, 143, 263, 264 },
    mouse = { 1, 2 },
}

local active = false
local currentAnimDict
local cancelKeybind

local function loadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(0)
    end
end

local function flattenDisabledControls(disable)
    local flat = {}
    local count = 0

    for key, enabled in pairs(disable) do
        local controls = enabled and DISABLE_CONTROLS[key]
        if controls then
            for i = 1, #controls do
                count += 1
                flat[count] = controls[i]
            end
        end
    end

    return count > 0 and flat or nil
end

local function disableControlsTick(controls)
    for i = 1, #controls do
        DisableControlAction(0, controls[i], true)
    end
end

---@class ProgressBarAnim
---@field dict string
---@field clip string
---@field flag? integer
---@field blendIn? number
---@field blendOut? number
---@field playbackRate? number
---@field lockX? boolean
---@field lockY? boolean
---@field lockZ? boolean

---@class ProgressBarOptions
---@field duration integer
---@field label? string
---@field useWhileDead? boolean
---@field canCancel? boolean
---@field disable? table<'move'|'sprint'|'car'|'combat'|'mouse', boolean>
---@field anim? ProgressBarAnim

---@param options ProgressBarOptions
---@return boolean completed
local function progressBar(options)
    if active then return false end

    local ped = lib.cache.ped

    if not options.useWhileDead and IsPedDeadOrDying(ped, true) then
        return false
    end

    active = true

    if options.anim then
        currentAnimDict = options.anim.dict
        loadAnimDict(currentAnimDict)
        TaskPlayAnim(
            ped, currentAnimDict, options.anim.clip,
            options.anim.blendIn or 8.0, options.anim.blendOut or -8.0, -1,
            options.anim.flag or 49, options.anim.playbackRate or 0.0,
            options.anim.lockX or false, options.anim.lockY or false, options.anim.lockZ or false
        )
    end

    if cancelKeybind then
        cancelKeybind:disable(not options.canCancel)
    end

    SendNUIMessage({ type = 'progressBar', data = { active = true, label = options.label or '', duration = options.duration } })

    local disabledControls = options.disable and flattenDisabledControls(options.disable)

    CreateThread(function()
        while active do
            if disabledControls then
                disableControlsTick(disabledControls)
            end

            if not options.useWhileDead and IsPedDeadOrDying(ped, true) then
                active = false
            end

            Wait(0)
        end
    end)

    local startTime = GetGameTimer()

    while active do
        if GetGameTimer() - startTime >= options.duration then
            break
        end

        Wait(0)
    end

    local completed = active
    active = false

    if cancelKeybind then
        cancelKeybind:disable(true)
    end

    if currentAnimDict then
        ClearPedTasks(ped)
        RemoveAnimDict(currentAnimDict)
        currentAnimDict = nil
    end

    SendNUIMessage({ type = 'progressBar', data = { active = false } })

    return completed
end

lib.progressBar = progressBar

cancelKeybind = lib.addKeybind({
    name = 'progressCancel',
    description = lib.locale('keybinds.progress_cancel'),
    defaultKey = 'BACK',
    onPressed = function()
        active = false
    end,
})

if cancelKeybind then
    cancelKeybind:disable(true)
end
