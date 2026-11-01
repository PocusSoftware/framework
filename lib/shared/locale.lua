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

--- The language in use, set by lib.setLocale.
local currentLang = 'en'
--- Keys whose string came from `currentLang`. English never overwrites them, so a translation
--- wins over the English of any addon, whatever order they load in.
---@type table<string, true>
local translated = {}
--- Whether any locale folder had a file for `currentLang`, to warn once when none has.
local foundLang = false

---@param root string folder holding `<key>.json`
---@param key string
---@return table? nil when the folder has no file for that language
local function loadLocaleFile(root, key)
    local data = LoadResourceFile(resourceName, ('%s/%s.json'):format(root, key))
    return data and json.decode(data) or nil
end

--- Flattens `locales` into the dictionary, resolving `${key}` references against its top level.
---@param locales table
---@param isTranslation boolean strings of `currentLang` (not English)
local function addToDict(locales, isTranslation)
    for k, v in pairs(flattenDict(locales, {})) do
        if isTranslation or not translated[k] then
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
            if isTranslation then translated[k] = true end
        end
    end
end

--- Adds a locale folder's English and `currentLang` strings. A folder may hold strings for any
--- key, not only its own: a translation addon can ship `de.json` for core and every mode.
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

local function warnIfUntranslated()
    if currentLang ~= 'en' and not foundLang then
        print(("^3[locale] no locale folder has '%s.json', falling back to English^7"):format(currentLang))
    end
end

--- Switches the language: core's strings, then every loaded addon's, in load order.
---@param key? string defaults to the `pocus:locale` convar
function lib.setLocale(key)
    currentLang = key or lib.getLocaleKey()
    table.wipe(dict)
    table.wipe(translated)
    foundLang = false

    addRoot('locales')
    local roots = lib.addon and lib.addon.localeRoots() or {}
    for i = 1, #roots do
        addRoot(roots[i])
    end

    -- Before boot only core is in, the addons' files are still to come.
    if lib.addon and lib.addon.isBooted() then warnIfUntranslated() end
    TriggerEvent('lib:localeChanged', currentLang)
end

--- Adds one addon's strings to the current dictionary, before its modules load, so the
--- locale calls they make at load time already resolve.
---@param root string folder holding `<key>.json`
function lib.addLocaleRoot(root)
    addRoot(root)
end

--- Warns when the chosen language has no strings anywhere, the addon boot calls it once.
lib.checkLocale = warnIfUntranslated

lib.setLocale()
