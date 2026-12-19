local GetConvar = GetConvar
local pairs = pairs
local pcall = pcall
local table_sort = table.sort
local tonumber = tonumber
local tostring = tostring
local type = type

local lib = _G.lib
local isServer in lib

---@class AddonDefinition
---@field name string folder name under addons/, also the module root (`addons.<name>.*`)
---@field version? string `major.minor.patch`, required for other addons to pin it
---@field repository? string `http(s)://` URL of the addon's source repository
---@field type? 'gamemode'|'ui'|'map'|'feature'|'locale' a `locale` addon (translations only) loads after all others, so its strings win
---@field dependencies? table<string, AddonVersionSpec> addons that must load first, e.g. `{ example = '>=1.0.0' }`; a missing or mismatched one skips this addon
---@field optionalDependencies? table<string, AddonVersionSpec> same format, loaded first when present; a missing one never skips this addon, a present one with a mismatched version does
---@field netevents? boolean load `netevents.lua` (next to addon.lua) and register its events before the entries
---@field shared? string[] module paths relative to the addon folder, loaded on both sides
---@field client? string[]
---@field server? string[]

---@alias AddonState 'defined'|'loaded'|'skipped'|'failed'

---@alias AddonVersionSpec string|true

---@class AddonDependency
---@field name string
---@field op? '='|'>=' nil accepts any version
---@field version? number[] major, minor, patch
---@field spec string `name` or `name>=x.y.z`, for log lines

---@class Addon
---@field definition AddonDefinition
---@field state AddonState
---@field reason? string why it was skipped or failed
---@field version? number[]
---@field dependencies AddonDependency[]
---@field optionalDependencies AddonDependency[]

local addon = {}
core.addon = addon

---@type table<string, Addon>
local addons = {}
---@type string[]
local definedOrder = {}
local booted = false

---@param message string
local function log(message)
    lib.log(('[addon] %s'):format(message))
end

---@param list string[]?
---@param field string
---@param name string
local function assertList(list, field, name)
    if list == nil then return end
    assert(type(list) == 'table', ('addon %s: %s must be a list'):format(name, field))
    for i = 1, #list do
        assert(type(list[i]) == 'string', ('addon %s: %s[%d] must be a string'):format(name, field, i))
    end
end

---@param version string
---@return number[]?
local function parseVersion(version)
    local major, minor, patch = version:match('^(%d+)%.(%d+)%.(%d+)$')
    if not major then return end
    return { tonumber(major), tonumber(minor), tonumber(patch) }
end

---@param a number[]
---@param b number[]
---@return integer -1, 0 or 1
local function compareVersions(a, b)
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] < b[i] and -1 or 1 end
    end
    return 0
end

---@param a AddonDependency
---@param b AddonDependency
local function byName(a, b)
    return a.name < b.name
end

---@param map table<string, AddonVersionSpec>?
---@param field string
---@param name string
---@return AddonDependency[] sorted by name, so load order and log lines stay stable
local function parseDependencies(map, field, name)
    ---@type AddonDependency[]
    local parsed = {}
    if map == nil then return parsed end
    assert(type(map) == 'table', ('addon %s: %s must be a table of name = version'):format(name, field))
    for depName, spec in pairs(map) do
        assert(type(depName) == 'string' and depName:match('^[%w_]+$'), ('addon %s: %s keys must be addon names'):format(name, field))
        local dependency = { name = depName, spec = depName }
        if spec ~= true then
            ---@type string?, string?
            local op, version
            if type(spec) == 'string' then op, version = spec:match('^(>?=)(%d+%.%d+%.%d+)$') end
            assert(op, ('addon %s: %s.%s must be true, \'=x.y.z\' or \'>=x.y.z\''):format(name, field, depName))
            dependency.op = op
            dependency.version = parseVersion(version)
            dependency.spec = depName .. spec
        end
        parsed[#parsed + 1] = dependency
    end
    table_sort(parsed, byName)
    return parsed
end

---@param dependency AddonDependency
---@param depEntry Addon
---@return string? reason nil when the loaded version satisfies the constraint
local function versionMismatch(dependency, depEntry)
    local op = dependency.op
    if not op then return end
    local version = depEntry.version
    if not version then
        return ('%s has no version, needs %s'):format(dependency.name, dependency.spec)
    end
    local order = compareVersions(version, dependency.version)
    if (op == '=' and order ~= 0) or (op == '>=' and order < 0) then
        return ('%s %s does not satisfy %s'):format(dependency.name, depEntry.definition.version, dependency.spec)
    end
end

---@param definition AddonDefinition
function addon.define(definition)
    local name = definition.name
    assert(type(name) == 'string' and name:match('^[%w_]+$'), 'addon name must be letters, digits or _')
    assert(not addons[name], ('addon %s is defined twice'):format(name))
    assert(not booted, ('addon %s defined after boot'):format(name))
    assertList(definition.shared, 'shared', name)
    assertList(definition.client, 'client', name)
    assertList(definition.server, 'server', name)

    local version = definition.version
    assert(version == nil or (type(version) == 'string' and parseVersion(version)), ('addon %s: version must be major.minor.patch'):format(name))

    local repository = definition.repository
    assert(repository == nil or (type(repository) == 'string' and repository:match('^https?://%S+$')), ('addon %s: repository must be an http(s) URL'):format(name))

    addons[name] = {
        definition = definition,
        state = 'defined',
        version = version and parseVersion(version),
        dependencies = parseDependencies(definition.dependencies, 'dependencies', name),
        optionalDependencies = parseDependencies(definition.optionalDependencies, 'optionalDependencies', name),
    }
    definedOrder[#definedOrder + 1] = name
end

---@return table<string, true>
local function disabledSet()
    ---@type table<string, true>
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
    lib.removeLocaleRoot(('addons/%s/locales'):format(entry.definition.name))
    log(('%s %s: %s'):format(entry.definition.name, state, reason))
end

---@param name string
---@param paths? string[]
local function requireAll(name, paths)
    if not paths then return end
    for i = 1, #paths do
        lib.require(('addons.%s.%s'):format(name, paths[i]))
    end
end

---@param entry Addon
local function loadAddon(entry)
    local definition = entry.definition
    local name = definition.name

    lib.addLocaleRoot(('addons/%s/locales'):format(name))

    if definition.netevents then
        lib.defineNetEvents(lib.require(('addons.%s.netevents'):format(name)))
    end

    requireAll(name, definition.shared)
    requireAll(name, isServer and (definition.server or {}) or definition.client)
end

---@type fun(name: string, disabled: table<string, true>, visiting: table<string, true>)
local visit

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

    local dependencies = entry.dependencies
    for i = 1, #dependencies do
        local dependency = dependencies[i]
        local depName = dependency.name
        local depEntry = addons[depName]
        if not depEntry then
            visiting[name] = nil
            return setState(entry, 'skipped', ('missing dependency %s'):format(depName))
        end

        local mismatch = versionMismatch(dependency, depEntry)
        if mismatch then
            visiting[name] = nil
            return setState(entry, 'skipped', mismatch)
        end

        visit(depName, disabled, visiting)
        if depEntry.state ~= 'loaded' then
            visiting[name] = nil
            return setState(entry, 'skipped', ('dependency %s is %s'):format(depName, depEntry.state))
        end
    end

    local optional = entry.optionalDependencies
    for i = 1, #optional do
        local dependency = optional[i]
        local depEntry = addons[dependency.name]
        if depEntry then
            local mismatch = versionMismatch(dependency, depEntry)
            if mismatch then
                visiting[name] = nil
                return setState(entry, 'skipped', mismatch)
            end
            if not visiting[dependency.name] then visit(dependency.name, disabled, visiting) end
        end
    end
    visiting[name] = nil

    local ok, err = pcall(loadAddon, entry)
    if not ok then
        return setState(entry, 'failed', tostring(err))
    end

    entry.state = 'loaded'
end

function addon.boot()
    assert(not booted, 'addons already booted')
    booted = true

    local disabled = disabledSet()

    for i = 1, #definedOrder do
        local name = definedOrder[i]
        if addons[name].definition.type == 'locale' and not disabled[name] then
            local ok, err = pcall(lib.addLocaleRoot, ('addons/%s/locales'):format(name))
            if not ok then setState(addons[name], 'failed', tostring(err)) end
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
        local name = definedOrder[i]
        if addons[name].state == 'loaded' then
            loaded += 1
        end
    end
    log(('%d of %d loaded'):format(loaded, #definedOrder))
    lib.checkLocale()
end

---@param name string
---@return boolean
function addon.isLoaded(name)
    local entry = addons[name]
    return entry ~= nil and entry.state == 'loaded'
end

---@return { name: string, version?: string, repository?: string, state: AddonState, reason?: string }[]
function addon.list()
    ---@type { name: string, version?: string, repository?: string, state: AddonState, reason?: string }[]
    local list = {}
    for i = 1, #definedOrder do
        local entry = addons[definedOrder[i]]
        list[i] = { name = definedOrder[i], version = entry.definition.version, repository = entry.definition.repository, state = entry.state, reason = entry.reason }
    end
    return list
end

exports('addonLoaded', addon.isLoaded)
exports('listAddons', addon.list)
