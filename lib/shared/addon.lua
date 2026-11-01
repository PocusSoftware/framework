local GetConvar = GetConvar
local Citizen = Citizen
local pcall = pcall
local tostring = tostring
local type = type

local lib = _G.lib
local isServer in lib

---@class AddonDefinition
---@field name string folder name under addons/, also the module root (`addons.<name>.*`)
---@field version? string
---@field type? 'gamemode'|'ui'|'map'|'feature'|'locale' a `locale` addon (translations only) loads after all others, so its strings win
---@field dependencies? string[] addons that must load first; a missing one skips this addon
---@field optionalDependencies? string[] addons loaded first when present; never skips this addon
---@field netevents? boolean load `shared/netevents.lua` and register its events before the entries
---@field shared? string[] module paths relative to the addon folder, loaded on both sides
---@field client? string[]
---@field server? string[]

---@alias AddonState 'defined'|'loaded'|'skipped'|'failed'

---@class Addon
---@field definition AddonDefinition
---@field state AddonState
---@field reason? string why it was skipped or failed

local addon = {}
lib.addon = addon

---@type table<string, Addon>
local addons = {}
---@type string[] names in definition order
local definedOrder = {}
---@type string[] names in the order they loaded
local loadOrder = {}
local booted = false

--- Always visible, unlike print, which the debug convar gates.
---@param message string
local function log(message)
    Citizen.Trace(('[addon] %s\n'):format(message))
end

---@param list unknown
---@param field string
---@param name string
local function assertList(list, field, name)
    if list == nil then return end
    assert(type(list) == 'table', ('addon %s: %s must be a list'):format(name, field))
    for i = 1, #list do
        assert(type(list[i]) == 'string', ('addon %s: %s[%d] must be a string'):format(name, field, i))
    end
end

--- Called by each `addons/<name>/addon.lua`. Only stores the definition; nothing loads
--- until boot, so the order of the addon.lua files doesn't matter.
---@param definition AddonDefinition
function addon.define(definition)
    local name = definition.name
    assert(type(name) == 'string' and name:match('^[%w_]+$'), 'addon name must be letters, digits or _')
    assert(not addons[name], ('addon %s is defined twice'):format(name))
    assert(not booted, ('addon %s defined after boot'):format(name))
    assertList(definition.dependencies, 'dependencies', name)
    assertList(definition.optionalDependencies, 'optionalDependencies', name)
    assertList(definition.shared, 'shared', name)
    assertList(definition.client, 'client', name)
    assertList(definition.server, 'server', name)

    addons[name] = { definition = definition, state = 'defined' }
    definedOrder[#definedOrder + 1] = name
end

---@return table<string, true>
local function disabledSet()
    local set = {}
    for name in GetConvar('pocus:addons:disabled', ''):gmatch('[^,%s]+') do
        set[name] = true
    end
    return set
end

---@param entry Addon
---@param state AddonState
---@param reason string
local function setState(entry, state, reason)
    entry.state = state
    entry.reason = reason
    log(('%s %s: %s'):format(entry.definition.name, state, reason))
end

---@param name string
---@param paths? string[]
local function requireAll(name, paths)
    if not paths then return end
    for i = 1, #paths do
        lib.require(('addons.%s.%s'):format(name, paths[i]:gsub('/', '.')))
    end
end

---@param entry Addon
local function loadAddon(entry)
    local definition = entry.definition
    local name = definition.name

    lib.addLocaleRoot(('addons/%s/locales'):format(name))

    if definition.netevents then
        lib.defineNetEvents(lib.require(('addons.%s.shared.netevents'):format(name)))
    end

    requireAll(name, definition.shared)
    requireAll(name, isServer and definition.server or definition.client)
end

local visit

--- Depth first, so every dependency is settled before its dependents.
---@param name string
---@param disabled table<string, true>
---@param visiting table<string, true>
visit = function(name, disabled, visiting)
    local entry = addons[name]
    if entry.state ~= 'defined' then return end

    if disabled[name] then
        return setState(entry, 'skipped', 'disabled by pocus:addons:disabled')
    end

    if visiting[name] then
        return setState(entry, 'skipped', 'circular dependency')
    end
    visiting[name] = true

    local dependencies = entry.definition.dependencies or {}
    for i = 1, #dependencies do
        local dependency = dependencies[i]
        local depEntry = addons[dependency]
        if not depEntry then
            visiting[name] = nil
            return setState(entry, 'skipped', ('missing dependency %s'):format(dependency))
        end

        visit(dependency, disabled, visiting)
        if depEntry.state ~= 'loaded' then
            visiting[name] = nil
            return setState(entry, 'skipped', ('dependency %s is %s'):format(dependency, depEntry.state))
        end
    end

    local optional = entry.definition.optionalDependencies or {}
    for i = 1, #optional do
        if addons[optional[i]] and not visiting[optional[i]] then visit(optional[i], disabled, visiting) end
    end
    visiting[name] = nil

    local ok, err = pcall(loadAddon, entry)
    if not ok then
        return setState(entry, 'failed', tostring(err))
    end

    entry.state = 'loaded'
    loadOrder[#loadOrder + 1] = name
end

--- Loads every defined addon in dependency order. Each side's core entry calls this once,
--- after core is ready. A broken or unmet addon is logged and skipped, never fatal.
function addon.boot()
    assert(not booted, 'addons already booted')
    booted = true

    local disabled = disabledSet()

    -- Translation addons go first for the strings other addons read while loading (command
    -- help, keybind and setting labels), and load last so their strings win over the
    -- translations the others ship themselves.
    for i = 1, #definedOrder do
        local name = definedOrder[i]
        if addons[name].definition.type == 'locale' and not disabled[name] then
            lib.addLocaleRoot(('addons/%s/locales'):format(name))
        end
    end

    for pass = 1, 2 do
        for i = 1, #definedOrder do
            local name = definedOrder[i]
            if (addons[name].definition.type == 'locale') == (pass == 2) then
                visit(name, disabled, {})
            end
        end
    end

    local loaded = 0
    for i = 1, #definedOrder do
        if addons[definedOrder[i]].state == 'loaded' then loaded += 1 end
    end
    log(('%d of %d loaded'):format(loaded, #definedOrder))
    lib.checkLocale()
end

---@return boolean
function addon.isBooted()
    return booted
end

---@param name string
---@return boolean
function addon.isLoaded(name)
    local entry = addons[name]
    return entry ~= nil and entry.state == 'loaded'
end

--- Name, state and reason of every defined addon, in definition order.
---@return { name: string, state: AddonState, reason?: string }[]
function addon.list()
    local list = {}
    for i = 1, #definedOrder do
        local entry = addons[definedOrder[i]]
        list[i] = { name = definedOrder[i], state = entry.state, reason = entry.reason }
    end
    return list
end

--- Locale folders of loaded addons in load order, read by lib.setLocale.
---@return string[]
function addon.localeRoots()
    local roots = {}
    for i = 1, #loadOrder do
        roots[i] = ('addons/%s/locales'):format(loadOrder[i])
    end
    return roots
end

exports('addonLoaded', addon.isLoaded)
exports('listAddons', addon.list)
