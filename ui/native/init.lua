--- The default UI pack: GTA's own scaleforms, timer bars, sounds and particle effects, the way
--- GTA Online shows every game moment.

local hud = require('ui.native.hud')
local sounds = require('ui.native.sounds')
local effects = require('ui.native.effects')
local menu = require('ui.native.menu')

---@param active boolean
---@param label string?
---@param duration integer?
local function progress(active, label, duration)
    -- TEMP: still the NUI bar, until there is a native one.
    SendNUIMessage({ type = 'progressBar', data = { active = active, label = label, duration = duration } })
end

lib.ui.register({
    timerBar = hud.timerBar,
    shard = hud.shard,
    wasted = hud.wasted,
    midsized = hud.midsized,
    instructional = hud.instructional,
    helpText = hud.helpText,
    feed = hud.feed,
    sound = sounds.play,
    timerWarning = sounds.timerWarning,
    effect = effects.burst,
    attachEffect = effects.attach,
    stopEffect = effects.stop,
    openMenu = menu.open,
    menuBack = menu.back,
    closeMenu = menu.close,
    isMenuOpen = menu.isOpen,
    progress = progress,
})

-- The parts that show game events by themselves.
require('ui.native.game')
require('ui.native.celebration')
require('ui.native.info')
