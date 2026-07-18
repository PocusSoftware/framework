local GetConvar = GetConvar
local LoadResourceFile = LoadResourceFile
local json = json
local pairs = pairs
local type = type
local print = print

local elib = _G.elib
local resourceName = elib.resourceName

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
function elib.locale(str, ...)
    local lstr = dict[str]

    if not lstr then return str end
    if ... then return lstr:format(...) end

    return lstr
end

---@return table<string, string>
function elib.getLocales()
    return dict
end

---@return string
function elib.getLocaleKey()
    return GetConvar('pocus:locale', 'en')
end

---@param key string
---@return table
local function loadLocaleFile(key)
    local data = LoadResourceFile(resourceName, ('locales/%s.json'):format(key))

    if not data then
        if key ~= 'en' then
            print(("^3[locale] could not load 'locales/%s.json'^7"):format(key))
        end

        return {}
    end

    return json.decode(data) or {}
end

---@param key? string
function elib.setLocale(key)
    local lang = key or elib.getLocaleKey()
    local locales = loadLocaleFile('en')

    if lang ~= 'en' then
        mergeDict(locales, loadLocaleFile(lang))
    end

    for k in pairs(dict) do
        dict[k] = nil
    end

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

    TriggerEvent('elib:localeChanged', lang)
end

elib.setLocale()
