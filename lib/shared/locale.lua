local GetConvar = GetConvar
local LoadResourceFile = LoadResourceFile
local json = json
local pairs = pairs
local type = type
local print = print

local lib = _G.lib
local resourceName = lib.resourceName

local dict = {}

---@param source table<string, any>
---@param target table<string, string>
---@param prefix? string
---@return table<string, string>
local function flattenDict(source, target, prefix)
    for key, value in pairs(source) do
        local fullKey = prefix and (prefix .. '.' .. key) or key

        if type(value) == 'table' then
            flattenDict(value, target, fullKey)
        else
            target[fullKey] = value
        end
    end

    return target
end

---@param target table
---@param source table
---@return table
local function mergeDict(target, source)
    for key, value in pairs(source) do
        if type(value) == 'table' and type(target[key]) == 'table' then
            mergeDict(target[key], value)
        else
            target[key] = value
        end
    end

    return target
end

---@param str string
---@param ... string | number
---@return string
function lib.locale(str, ...)
    local lstr = dict[str]

    if not lstr then return str end
    if ... then return lstr:format(...) end

    return lstr
end

---@return table<string, string>
function lib.getLocales()
    return dict
end

---@return string
function lib.getLocaleKey()
    return GetConvar('pocus:locale', 'en')
end

---@param root string folder holding `<key>.json`
---@param key string
---@return table
local function loadLocaleFile(root, key)
    local data = LoadResourceFile(resourceName, ('%s/%s.json'):format(root, key))

    if not data then
        if key ~= 'en' then
            print(("^3[locale] could not load '%s/%s.json'^7"):format(root, key))
        end

        return {}
    end

    return json.decode(data) or {}
end

--- Core strings, then each loaded addon's. Addons key their strings under their own name.
---@param key string
---@return table
local function loadLocales(key)
    local locales = loadLocaleFile('locales', key)
    local roots = lib.addon and lib.addon.localeRoots() or {}

    for i = 1, #roots do
        mergeDict(locales, loadLocaleFile(roots[i], key))
    end

    return locales
end

--- Flattens `locales` into the dictionary, resolving `${key}` references against its top level.
---@param locales table
local function addToDict(locales)
    for k, v in pairs(flattenDict(locales, {})) do
        if type(v) == 'string' then
            for var in v:gmatch('${[%w%s%p]-}') do
                local ref = locales[var:sub(3, -2)]

                if ref then
                    ref = ref:gsub('%%', '%%%%')
                    v = v:gsub(var, ref)
                end
            end
        end

        dict[k] = v
    end
end

---@param key? string
function lib.setLocale(key)
    local lang = key or lib.getLocaleKey()
    local locales = loadLocales('en')

    if lang ~= 'en' then
        mergeDict(locales, loadLocales(lang))
    end

    table.wipe(dict)
    addToDict(locales)

    TriggerEvent('lib:localeChanged', lang)
end

--- Adds one addon's strings to the current dictionary, before its modules load, so the
--- locale calls they make at load time already resolve.
---@param root string folder holding `<key>.json`
function lib.addLocaleRoot(root)
    local lang = lib.getLocaleKey()
    local locales = loadLocaleFile(root, 'en')

    if lang ~= 'en' then
        mergeDict(locales, loadLocaleFile(root, lang))
    end

    addToDict(locales)
end

lib.setLocale()
