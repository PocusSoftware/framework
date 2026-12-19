local GetConvar = GetConvar
local LoadResourceFile = LoadResourceFile
local json = json
local pairs = pairs
local type = type
local print = print

local lib = _G.lib
local resourceName = lib.resourceName

---@type table<string, string>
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

---@param str string
---@param ... string | number
---@return string
function lib.locale(str, ...)
    local lstr = dict[str]

    if not lstr then return str end
    if ... then return lstr:format(...) end

    return lstr
end

---@return string
function lib.getLocaleKey()
    return GetConvar('pocus:locale', 'en')
end

local currentLang = 'en'
---@type table<string, true>
local translated = {}
local foundLang = false

---@param root string folder holding `<key>.json`
---@param key string
---@return table? nil when the folder has no file for that language
local function loadLocaleFile(root, key)
    local data = LoadResourceFile(resourceName, ('%s/%s.json'):format(root, key))
    return data and json.decode(data) or nil
end

---@param locales table<string, string>
---@param isTranslation boolean strings of `currentLang` (not English)
local function addToDict(locales, isTranslation)
    for k, v in pairs(flattenDict(locales, {})) do
        if isTranslation or not translated[k] then
            if type(v) == 'string' then
                for var in v:gmatch('${[%w%s%p]-}') do
                    local ref = locales[var:sub(3, -2)]

                    if ref then
                        v = v:gsub(var, (ref:gsub('%%', '%%%%')))
                    end
                end
            end

            dict[k] = v
            if isTranslation then translated[k] = true end
        end
    end
end

---@param root string folder holding `<key>.json`
local function addRoot(root)
    local english = loadLocaleFile(root, 'en')
    if english then addToDict(english, false) end

    if currentLang ~= 'en' then
        local translation = loadLocaleFile(root, currentLang)
        if translation then
            foundLang = true
            addToDict(translation, true)
        end
    end
end

---@type string[]
local roots = {}
local warnOnSet = false

local function warnIfUntranslated()
    if currentLang ~= 'en' and not foundLang then
        print(("^3[locale] no locale folder has '%s.json', falling back to English^7"):format(currentLang))
    end
end

---@param key? string defaults to the `pocus:locale` convar
function lib.setLocale(key)
    currentLang = key or lib.getLocaleKey()
    table.wipe(dict)
    table.wipe(translated)
    foundLang = false

    addRoot('locales')
    for i = 1, #roots do
        addRoot(roots[i])
    end

    if warnOnSet then warnIfUntranslated() end
    TriggerEvent('lib:localeChanged', currentLang)
end

---@param root string
---@return boolean
local function detachRoot(root)
    for i = 1, #roots do
        if roots[i] == root then
            table.remove(roots, i)
            return true
        end
    end
    return false
end

---@param root string folder holding `<key>.json`
function lib.removeLocaleRoot(root)
    if detachRoot(root) then lib.setLocale(currentLang) end
end

---@param root string folder holding `<key>.json`
function lib.addLocaleRoot(root)
    detachRoot(root)
    roots[#roots + 1] = root
    addRoot(root)
end

function lib.checkLocale()
    warnOnSet = true
    warnIfUntranslated()
end

lib.setLocale()
