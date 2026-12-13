
if not lib.ui.isSelected('native', true) then return end

local hud = require('addons.ui_native.client.hud')
local sounds = require('addons.ui_native.client.sounds')
local effects = require('addons.ui_native.client.effects')
local menu = require('addons.ui_native.client.menu')
local countdown = require('addons.ui_native.client.countdown')
local damageNumber = require('addons.ui_native.client.damage')

---@type TickTask?
local progressTask

---@param active boolean
---@param label string?
---@param duration integer?
local function progress(active, label, duration)
    if progressTask then
        progressTask:stop()
        progressTask = nil
    end
    if not active or not duration or duration <= 0 then return end

    local title = label or ''
    local startedAt = GetGameTimer()
    progressTask = lib.tick.add(function(now)
        hud.progressBar(title, (now - startedAt) / duration)
    end)
end

lib.ui.register({
    scoreboard = require('addons.ui_native.client.scoreboard'),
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

require('addons.ui_native.client.game')
require('addons.ui_native.client.celebration')
require('addons.ui_native.client.info')
