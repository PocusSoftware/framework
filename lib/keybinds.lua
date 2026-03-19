if IsDuplicityVersion() then return end

local GetControlInstructionalButton = GetControlInstructionalButton
local IsPauseMenuActive = IsPauseMenuActive
local RegisterCommand = RegisterCommand
local RegisterKeyMapping = RegisterKeyMapping
local INPUT_HASH_FLAG = 0x80000000

local elib = _G.elib
local registeredKeybinds = {}

local keybindProto = {
    disabled = false,
    isPressed = false,
    defaultKey = '',
    defaultMapper = 'keyboard',
}

function keybindProto:getCurrentKey()
    return GetControlInstructionalButton(0, self.hash, true):sub(3)
end

function keybindProto:isControlPressed()
    return self.isPressed
end

function keybindProto:disable(toggle)
    self.disabled = toggle
end

local keybindMeta = {
    __index = function(self, key)
        if key == 'currentKey' then
            return keybindProto.getCurrentKey(self)
        end
        return keybindProto[key]
    end,
}

local function addKeybind(options)
    if registeredKeybinds[options.name] then
        error(('keybind "%s" is already registered'):format(options.name), 2)
    end

    options.hash = joaat('+' .. options.name) | INPUT_HASH_FLAG
    local keybind = setmetatable(options, keybindMeta)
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

elib.addKeybind = addKeybind
