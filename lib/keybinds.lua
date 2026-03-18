if rawget(_G, '__pocus_framework_keybinds_loaded') then return end
_G.__pocus_framework_keybinds_loaded = true

if IsDuplicityVersion() then return end

local GetControlInstructionalButton = GetControlInstructionalButton
local IsPauseMenuActive = IsPauseMenuActive
local RegisterCommand = RegisterCommand
local RegisterKeyMapping = RegisterKeyMapping
local INPUT_HASH_FLAG = 0x80000000

local internal = assert(rawget(_G, '__pocus_framework_internal'), 'pocus framework internals are not initialized')
local context = internal.getContext()
local frameworkElib = context.elib
local frameworkLib = context.lib
local registeredKeybinds = internal.getRegistry('keybinds')

local keybindState = {
    disabled = false,
    isPressed = false,
    defaultKey = '',
    defaultMapper = 'keyboard',
}

function keybindState:__index(index)
    return index == 'currentKey' and self:getCurrentKey() or keybindState[index]
end

function keybindState:getCurrentKey()
    return GetControlInstructionalButton(0, self.hash, true):sub(3)
end

function keybindState:isControlPressed()
    return self.isPressed
end

function keybindState:disable(toggle)
    self.disabled = toggle
end

---@param options table
---@return table
local function addKeybind(options)
    if registeredKeybinds[options.name] then
        error(('Keybind "%s" is already registered'):format(options.name), 2)
    end

    options.hash = joaat('+' .. options.name) | INPUT_HASH_FLAG
    local keybind = setmetatable(options, keybindState)
    registeredKeybinds[keybind.name] = keybind

    RegisterCommand(('+' .. keybind.name), function()
        if keybind.disabled or IsPauseMenuActive() then return end
        keybind.isPressed = true
        if keybind.onPressed then keybind:onPressed() end
    end, false)

    RegisterCommand(('-' .. keybind.name), function()
        if keybind.disabled or IsPauseMenuActive() then return end
        keybind.isPressed = false
        if keybind.onReleased then keybind:onReleased() end
    end, false)

    RegisterKeyMapping(('+' .. keybind.name), keybind.description, keybind.defaultMapper, keybind.defaultKey)

    if keybind.secondaryKey and keybind.secondaryKey ~= '' then
        RegisterKeyMapping(('~!+' .. keybind.name), keybind.description, keybind.secondaryMapper or keybind.defaultMapper, keybind.secondaryKey)
    end

    return keybind
end

frameworkLib.addKeybind = addKeybind
frameworkElib.addKeybind = addKeybind
