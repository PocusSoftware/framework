local SCHEMA_PATH <const> = 'core/shared/netevents.lua'
local TYPES_PATH <const> = 'types/netevents.lua'

---@param t table<string, any>
local function sortedKeys(t)
    ---@type string[]
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

---@param key string
local function pascal(key)
    return (key:lower():gsub('_(%l)', string.upper):gsub('^%l', string.upper))
end

---@param spec string
local function luaType(spec)
    local isOptional = spec:sub(-1) == '?'
    return isOptional and spec:sub(1, -2) or spec, isOptional
end

---@param schema string|table<string, string|table>
local function inlineType(schema)
    if type(schema) == 'string' then return (luaType(schema)) end

    ---@type string[]
    local fields = {}
    for _, field in ipairs(sortedKeys(schema)) do
        local fieldSchema = schema[field]
        local isOptional = type(fieldSchema) == 'string' and select(2, luaType(fieldSchema))
        fields[#fields + 1] = ('%s%s: %s'):format(field, isOptional and '?' or '', inlineType(fieldSchema))
    end
    return '{ ' .. table.concat(fields, ', ') .. ' }'
end

---@param args string[][]
local function params(args)
    ---@type string[]
    local out = {}
    for i = 1, #args do
        local kind, isOptional = luaType(args[i][2])
        out[i] = ('%s%s: %s'):format(args[i][1], isOptional and '?' or '', kind)
    end
    return table.concat(out, ', ')
end

local function withFirst(first, rest)
    return rest == '' and first or first .. ', ' .. rest
end

local function writeFile(path, lines)
    local file <close> = assert(io.open(path, 'w'))
    file:write(table.concat(lines, '\n'), '\n')
end

local ENUMS <const> = {
    { section = 'server', class = 'ServerEventNames' },
    { section = 'client', class = 'ClientEventNames' },
    { section = 'callbacks', class = 'CallbackNames' },
}

---@param schemas NetDefinitions
---@param add fun(line: string)
local function addEnums(schemas, add)
    for _, enum in ipairs(ENUMS) do
        local section = schemas[enum.section] or {}
        add(('---@class %s'):format(enum.class))
        for _, key in ipairs(sortedKeys(section)) do
            add(("---@field %s '%s'"):format(key, section[key].name))
        end
        add('')
    end
end

---@param add fun(line: string)
---@param section table<string, NetDefinition>
---@param prefix string
local function addPayloadClasses(add, section, prefix)
    for _, key in ipairs(sortedKeys(section)) do
        add(('---@class %s.%s'):format(prefix, pascal(key)))
        local payload = assert(section[key].payload)
        for _, field in ipairs(sortedKeys(payload)) do
            local fieldSchema = payload[field]
            local isOptional = type(fieldSchema) == 'string' and select(2, luaType(fieldSchema))
            add(('---@field %s%s %s'):format(field, isOptional and '?' or '', inlineType(fieldSchema)))
        end
        add('')
    end
end

---@param add fun(line: string)
---@param section table<string, NetDefinition>
---@param prefix string
---@param signature fun(name: string, class: string): string
---@param declaration string
local function addOverloads(add, section, prefix, signature, declaration)
    for _, key in ipairs(sortedKeys(section)) do
        add(('---@overload fun(%s)'):format(signature(section[key].name, ('%s.%s'):format(prefix, pascal(key)))))
    end
    local parameters = declaration:match('%((.-)%)') --[[@as string]]
    for param in parameters:gmatch('[%w_]+') do
        add(('---@param %s never'):format(param))
    end
    add(declaration)
    add('')
end

---@param schemas NetDefinitions
---@param isCore boolean
---@return string[]
local function buildTypes(schemas, isCore)
    ---@type string[]
    local out = {
        '---@meta',
        '---@diagnostic disable: undefined-doc-name',
        '',
    }
    local function add(line) out[#out + 1] = line end

    local server <const> = schemas.server or {}
    local client <const> = schemas.client or {}

    addEnums(schemas, add)

    addPayloadClasses(add, server, 'ServerPayload')
    addPayloadClasses(add, client, 'ClientPayload')

    addOverloads(add, server, 'ServerPayload', function(name, class)
        return ("name: '%s', handler: fun(src: integer, payload: %s)"):format(name, class)
    end, 'function lib.onServer(name, handler) end')

    addOverloads(add, server, 'ServerPayload', function(name, class)
        return ("name: '%s', payload: %s"):format(name, class)
    end, 'function lib.emitServer(name, payload) end')

    addOverloads(add, client, 'ClientPayload', function(name, class)
        return ("name: '%s', handler: fun(payload: %s)"):format(name, class)
    end, 'function lib.onClient(name, handler) end')

    addOverloads(add, client, 'ClientPayload', function(name, class)
        return ("target: integer|string, name: '%s', payload: %s"):format(name, class)
    end, 'function lib.emitClient(target, name, payload) end')

    if isCore then
        add('---@class lib.callback')
        add('lib.callback = {}')
        add('')
    end

    local callbacks <const> = schemas.callbacks or {}
    local callbackKeys <const> = sortedKeys(callbacks)

    for _, key in ipairs(callbackKeys) do
        local callback = callbacks[key]
        add(("---@overload fun(name: '%s', cb: fun(%s): %s)"):format(
            callback.name, withFirst('source: integer', params(callback.args)), callback.returns))
    end
    add('---@param name never')
    add('---@param cb never')
    add('function lib.callback.register(name, cb) end')
    add('')

    for _, key in ipairs(callbackKeys) do
        local callback = callbacks[key]
        add(('---@overload fun(%s): %s'):format(withFirst(("name: '%s'"):format(callback.name), params(callback.args)), callback.returns))
    end
    add('---@param name never')
    add('function lib.callback.await(name, ...) end')
    add('')

    for _, key in ipairs(callbackKeys) do
        local callback = callbacks[key]
        add(('---@overload fun(%s)'):format(withFirst(
            ("name: '%s', cb: fun(result: %s)"):format(callback.name, callback.returns), params(callback.args))))
    end
    add('---@param name never')
    add('function lib.callback.trigger(name, ...) end')

    return out
end

---@type NetDefinitions
local coreSchemas = dofile(SCHEMA_PATH)

writeFile(TYPES_PATH, buildTypes(coreSchemas, true))

local folders = { 'tools/addon_template' }
local listing <close> = assert(io.popen('ls -1 addons 2>/dev/null'))
for name in listing:lines() do
    folders[#folders + 1] = 'addons/' .. name
end

for _, folder in ipairs(folders) do
    local schemaPath = folder .. '/netevents.lua'
    local probe = io.open(schemaPath)
    if probe then
        probe:close()
        writeFile(folder .. '/types.lua', buildTypes(dofile(schemaPath), false))
    end
end
