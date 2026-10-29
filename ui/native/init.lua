--- The default UI pack: GTA's own scaleforms, timer bars, sounds and particle effects, the way
--- GTA Online shows every game moment.

local hud = require('ui.native.hud')
local sounds = require('ui.native.sounds')
local effects = require('ui.native.effects')
local menu = require('ui.native.menu')

---@type integer bumped on every start or stop, an older progress thread ends with it
local progressToken = 0

--- The progress of `lib.progressBar` as a filling timer bar until it is done or cancelled.
---@param active boolean
---@param label string?
---@param duration integer?
local function progress(active, label, duration)
    progressToken += 1
    if not active or not duration or duration <= 0 then return end

    local token = progressToken
    local startedAt = GetGameTimer()
    CreateThread(function()
        while progressToken == token do
            hud.progressBar(label or '', (GetGameTimer() - startedAt) / duration)
            Wait(0)
        end
    end)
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
