local type = type

local lib = _G.lib

--- Player settings, separate from how they are shown. Features define what can be set (core:
--- recoil, radio, time; addons their own, e.g. music), a settings UI lists and changes them
--- through here. The menu addon is one such UI, a NUI can be another.

---@class SettingDefinition
---@field label string shown by settings UIs
---@field kind 'toggle'|'choice' a toggle's value is a boolean, a choice's the index into `choices`
---@field choices? string[] labels of a choice setting
---@field get fun(): boolean|integer
---@field set fun(value: boolean|integer)

---@class SettingListing : SettingDefinition
---@field key string

local settings = {}
lib.settings = settings

---@type SettingListing[]
local ordered = {}
---@type table<string, SettingListing>
local byKey = {}

--- Adds a setting. Settings UIs list them in the order they were defined.
---@param key string
---@param definition SettingDefinition
function settings.define(key, definition)
    assert(not byKey[key], ('setting %s is defined twice'):format(key))
    assert(definition.kind == 'toggle' or (definition.kind == 'choice' and type(definition.choices) == 'table'),
        ('setting %s needs kind toggle, or kind choice with choices'):format(key))

    local listing = setmetatable({ key = key }, { __index = definition }) --[[@as SettingListing]]
    ordered[#ordered + 1] = listing
    byKey[key] = listing
end

--- Every setting, in definition order.
---@return SettingListing[]
function settings.list()
    return ordered
end

---@param key string
---@return boolean|integer?
function settings.get(key)
    local listing = byKey[key]
    return listing and listing.get()
end

---@param key string
---@param value boolean|integer
function settings.set(key, value)
    local listing = byKey[key]
    if listing then listing.set(value) end
end

--- Flips a toggle, or moves a choice by `step` (wrapping around), the way Left/Right does.
---@param key string
---@param step? integer defaults to 1
function settings.step(key, step)
    local listing = byKey[key]
    if not listing then return end

    if listing.kind == 'toggle' then
        listing.set(not listing.get())
        return
    end

    local count = #listing.choices
    local index = listing.get() --[[@as integer]]
    listing.set((index - 1 + (step or 1)) % count + 1)
end
