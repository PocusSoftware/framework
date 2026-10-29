local GetControlInstructionalButton = GetControlInstructionalButton
local GetPauseMenuState = GetPauseMenuState
local IsPauseMenuActive = IsPauseMenuActive
local IsNuiFocused = IsNuiFocused
local IsWarningMessageActive = IsWarningMessageActive
local RegisterKeyMapping = RegisterKeyMapping
local PM_INACTIVE <const> = 0
local INPUT_HASH_FLAG <const> = 0x80000000

local lib = _G.lib
local registeredKeybinds = {}

--- Whether a menu has the keyboard: the pause menu with its settings and store, a NUI page
--- with focus or a warning screen. Key mappings still fire then, their handlers check this.
---@return boolean
function lib.isInputBlocked()
    return IsPauseMenuActive() or GetPauseMenuState() ~= PM_INACTIVE or IsNuiFocused() or IsWarningMessageActive()
end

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

    lib.addCommand(('+' .. keybind.name), function()
        if keybind.disabled or lib.isInputBlocked() then return end
        keybind.isPressed = true
        if keybind.onPressed then keybind:onPressed() end
    end)

    -- A release always counts, a key let go in a menu must not stay held.
    lib.addCommand(('-' .. keybind.name), function()
        if not keybind.isPressed then return end
        keybind.isPressed = false
        if keybind.onReleased then keybind:onReleased() end
    end)

    RegisterKeyMapping(('+' .. keybind.name), keybind.description, keybind.defaultMapper, keybind.defaultKey)

    if keybind.secondaryKey and keybind.secondaryKey ~= '' then
        RegisterKeyMapping(('~!+' .. keybind.name), keybind.description, keybind.secondaryMapper or keybind.defaultMapper, keybind.secondaryKey)
    end

    return keybind
end

lib.addKeybind = addKeybind
