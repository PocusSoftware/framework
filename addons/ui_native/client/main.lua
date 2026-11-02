
if not lib.ui.isSelected('native') then return end

local hud = require('addons.ui_native.client.hud')
local sounds = require('addons.ui_native.client.sounds')
local effects = require('addons.ui_native.client.effects')
local menu = require('addons.ui_native.client.menu')
local countdown = require('addons.ui_native.client.countdown')
local damageNumber = require('addons.ui_native.client.damage')

---@type integer bumped on every start or stop, an older progress thread ends with it
local progressToken = 0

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
    countdown = countdown,
    damageNumber = damageNumber,
})

-- The parts that show game events by themselves.
require('addons.ui_native.client.game')
require('addons.ui_native.client.celebration')
require('addons.ui_native.client.info')
require('addons.ui_native.client.idoverhead')
