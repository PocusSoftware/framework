--- The UI the framework draws through. Game modes and menus only ever call `lib.ui.*`, a UI pack
--- fills in how each hook looks by registering itself. Without a pack every hook falls back to
--- doing nothing (or printing), so the framework runs headless.
---
--- UI packs are addons (`addons/ui_native` ships with the framework). The `pocus:ui` convar names
--- the one that registers, `native` by default; clients only see it when it is set with `setr`.
--- A pack checks `lib.ui.isSelected(name)` before registering. `none` selects no addon, for a
--- UI that registers itself from its own resource through `exports.pocus_framework:registerUi`.
--- Hooks called every frame (timer bars, instructional buttons) are slow across resources, an
--- in-resource pack is preferred.

local GetConvar = GetConvar
local Wait = Wait
local print = print

local lib = _G.lib

local DEFAULT_PACK <const> = 'native'
local NO_PACK <const> = 'none'

local function noop() end

---@class UiProvider
---@field timerBar? fun(index: integer, title: string, value: string, rgb: integer[]?) one timer bar for this frame, index 1 is the lowest
---@field shard? fun(title: string, message: string, duration: integer) big centred message
---@field wasted? fun(title: string, message: string, duration: integer) the death message
---@field midsized? fun(title: string, message: string, colour: integer, duration: integer) coloured band, colour is a HUD colour id
---@field instructional? fun(buttons: { control: integer, label: string }[]) control hints for this frame
---@field helpText? fun(text: string) help text for this frame
---@field feed? fun(text: string) a ticker message
---@field sound? fun(key: string) a named UI sound
---@field timerWarning? fun(timer: string, msLeft: number) called every frame while the timer named `timer` runs
---@field effect? fun(key: string, coords: vector3, rgb: integer[]?) a named one shot particle effect
---@field attachEffect? fun(key: string, entity: integer, offset: vector3, rotation?: vector3): integer? a named looped effect on an entity, must run inside a thread
---@field stopEffect? fun(handle: integer)
---@field openMenu? fun(options: MenuOptions) as a submenu when one is open
---@field menuBack? fun() back to the menu before, closes when there is none
---@field closeMenu? fun()
---@field isMenuOpen? fun(): boolean
---@field notify? fun(options: NotifyOptions)
---@field progress? fun(active: boolean, label: string?, duration: integer?) shows or hides the progress of `lib.progressBar`
---@field countdown? fun(from: integer, stepMs: integer) the round start countdown, from `from` down to go; blocks until it is done
---@field damageNumber? fun(damage: number, hitType: 'armor'|'health', coords: vector3) a hit the player dealt, shown where it landed

---@class MenuRow
---@field label string
---@field value (fun(): string)? shown on the right
---@field change fun(step: integer)? Left/Right, step is -1 or 1 (or +-fastStep)
---@field fastStep integer? Left/Right repeat while held, with Shift they step by this many
---@field select fun()? Enter

---@class MenuOptions
---@field title string
---@field rows MenuRow[]
---@field onClose fun()? when it is left by Backspace or by closing the whole menu

---@type UiProvider
local FALLBACK <const> = {
    timerBar = noop,
    shard = noop,
    wasted = noop,
    midsized = noop,
    instructional = noop,
    helpText = noop,
    feed = noop,
    sound = noop,
    timerWarning = noop,
    effect = noop,
    attachEffect = noop,
    stopEffect = noop,
    openMenu = function(options)
        print(('[ui] no UI pack loaded, menu "%s" can not be shown'):format(options.title))
    end,
    menuBack = noop,
    closeMenu = noop,
    isMenuOpen = function() return false end,
    notify = function(options)
        print(('[notify:%s] %s%s'):format(
            options.type or 'info',
            options.title or '',
            options.description and (' - ' .. options.description) or ''
        ))
    end,
    progress = noop,
    -- Without a pack the countdown still takes its time, players stay frozen as long.
    countdown = function(from, stepMs) Wait(from * stepMs) end,
    damageNumber = noop,
}

---@class LibUi : UiProvider
local ui = {}
for hook, fallback in pairs(FALLBACK) do
    ui[hook] = fallback
end

--- Puts the provider's hooks in place of the current ones. Hooks it leaves out stay as they
--- are, so a pack can replace only some of another's.
---@param provider UiProvider
function ui.register(provider)
    for hook, handler in pairs(provider) do
        if FALLBACK[hook] == nil then
            print(('[ui] unknown hook "%s" ignored'):format(hook))
        else
            ui[hook] = handler
        end
    end
end

---@class UiSoundSpec
---@field name string GTA frontend sound name
---@field set string? its soundset

--- GTA frontend sounds addons bring along for their `ui.sound` keys, e.g. a mode's own
--- goal horn. The native pack plays them, other packs may map the keys however they like.
---@type table<string, UiSoundSpec>
ui.soundSpecs = {}

--- Adds or replaces sounds by key. Several addons may define the same key.
---@param specs table<string, UiSoundSpec>
function ui.defineSounds(specs)
    for key, spec in pairs(specs) do
        ui.soundSpecs[key] = spec
    end
end

lib.ui = ui
exports('registerUi', ui.register)

local selectedPack <const> = GetConvar('pocus:ui', DEFAULT_PACK)

--- Whether the `pocus:ui` convar picks the pack named `name`.
---@param name string
---@return boolean
function ui.isSelected(name)
    return selectedPack ~= NO_PACK and selectedPack == name
end
