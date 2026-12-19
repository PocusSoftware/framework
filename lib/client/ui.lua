
local GetConvar = GetConvar
local Wait = Wait
local print = print

local lib = _G.lib

local NO_PACK <const> = 'none'

local function noop() end

---@class InstructionalButton
---@field control integer
---@field label string

---@class WorldHint
---@field id string
---@field kind string
---@field x integer
---@field y integer

---@class UiProvider
---@field modeHud? fun(title?:string, status?:string, hint?:string, balance?:string)
---@field worldHints? fun(items:WorldHint[])
---@field [string] function
---@field scoreboard? fun(data: ScoreboardData?, countdown?: string) draw this frame, nil releases the board
---@field timerBar? fun(index: integer, title: string, value: string, rgb: integer[]?) one timer bar for this frame, index 1 is the lowest
---@field shard? fun(title: string, message: string, duration: integer) big centred message
---@field wasted? fun(title: string, message: string, duration: integer) the death message
---@field midsized? fun(title: string, message: string, colour: integer, duration: integer) coloured band, colour is a HUD colour id
---@field instructional? fun(buttons: InstructionalButton[]) control hints for this frame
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
---@field countdown? fun(from: integer, stepMs: integer, cancelled?: fun(): boolean) the round start countdown, from `from` down to go; blocks until it is done or `cancelled` returns true
---@field damageNumber? fun(damage: number, hitType: 'armor'|'health', coords: vector3) a hit the player dealt, shown where it landed

---@class MenuRow
---@field label string
---@field value (fun(): string)? shown on the right
---@field change fun(step: integer)? Left/Right, step is -1 or 1 (or +-fastStep)
---@field fastStep integer? Left/Right repeat while held, with Shift they step by this many
---@field submenu boolean|(fun(): boolean)?
---@field select fun()? Enter

---@class MenuOptions
---@field title string
---@field rows MenuRow[]
---@field onClose fun()? when it is left by Backspace or by closing the whole menu

---@type UiProvider
local FALLBACK <const> = {
    scoreboard = noop,
    modeHud = noop,
    worldHints = noop,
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
    countdown = function(from, stepMs, cancelled)
        local endsAt = GetGameTimer() + from * stepMs
        while GetGameTimer() < endsAt and not (cancelled and cancelled()) do
            Wait(0)
        end
    end,
    damageNumber = noop,
}

---@class SoundSpec
---@field name string GTA frontend sound name
---@field set string? its soundset

---@type table<string, SoundSpec>
local soundSpecs = {}

---@class LibSounds
---@field play fun(key: string) plays a named sound through the loaded UI pack
local sounds = { play = FALLBACK.sound }
lib.sounds = sounds

---@param specs table<string, SoundSpec>
function sounds.register(specs)
    for key, spec in pairs(specs) do
        soundSpecs[key] = spec
    end
end

---@param key string
---@return SoundSpec?
function sounds.get(key)
    return soundSpecs[key]
end

---@class LibUi : UiProvider
local ui = {}
for hook, fallback in pairs(FALLBACK) do
    ui[hook] = fallback
end

---@param provider UiProvider
function ui.register(provider)
    for hook, handler in pairs(provider --[[@as table<string, function>]]) do
        if FALLBACK[hook] == nil then
            print(('[ui] unknown hook "%s" ignored'):format(hook))
        else
            ui[hook] = handler
            if hook == 'sound' then sounds.play = handler --[[@as fun(key: string)]] end
        end
    end
end

lib.ui = ui

exports('registerUi', ui.register)

---@return boolean
function ui.hasScoreboard()
    return ui.scoreboard ~= FALLBACK.scoreboard
end

local selectedPack <const> = GetConvar('pocus:ui', 'modern')

---@param name string
---@param defaultIfUnset? boolean
---@return boolean
function ui.isSelected(name, defaultIfUnset)
    if selectedPack == '' then return defaultIfUnset == true end
    return selectedPack ~= NO_PACK and selectedPack == name
end
