local type = type

---@class SettingDefinition
---@field feature? string Gamemode option shared by related settings. Defaults to the setting key.
---@field available? fun(): boolean Additional check for settings controlled by a gamemode.
---@field label string shown by settings UIs
---@field kind 'toggle'|'choice' a toggle's value is a boolean, a choice's the index into `choices`
---@field choices? string[] labels of a choice setting
---@field get fun(): boolean|integer
---@field set fun(value: boolean|integer)

---@class SettingListing : SettingDefinition
---@field key string

local settings = {}
core.settings = settings

---@type SettingListing[]
local ordered = {}
---@type table<string, SettingListing>
local byKey = {}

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

---@param listing SettingListing
local function allowed(listing)
    return core.gamemode.isFeatureAllowed(listing.feature or listing.key)
      and (not listing.available or listing.available())
end

---@return SettingListing[]
function settings.list()
    ---@type SettingListing[]
    local rows = {}
    for _, listing in ipairs(ordered) do
        if allowed(listing) then rows[#rows + 1] = listing end
    end
    return rows
end

---@param key string
---@return boolean|integer?
function settings.get(key)
    local listing = byKey[key]
    if listing and allowed(listing) then return listing.get() end
end

---@param key string
---@param value boolean|integer
function settings.set(key, value)
    local listing = byKey[key]
    if listing and allowed(listing) then listing.set(value) end
end

---@param key string
---@param step? integer defaults to 1
function settings.step(key, step)
    local listing = byKey[key]
    if not listing or not allowed(listing) then return end

    if listing.kind == 'toggle' then
        listing.set(not listing.get())
        return
    end

    local count = #listing.choices
    local index = listing.get() --[[@as integer]]
    listing.set((index - 1 + (step or 1)) % count + 1)
end

exports('listSettings', function()
    ---@type {key:string, label:string, kind:string, choices?:string[], value:boolean|integer}[]
    local rows = {}
    for i, listing in ipairs(settings.list()) do
        rows[i] = { key = listing.key, label = listing.label, kind = listing.kind, choices = listing.choices, value = listing.get() }
    end
    return rows
end)
exports('getSetting', settings.get)
exports('setSetting', settings.set)
exports('stepSetting', settings.step)
