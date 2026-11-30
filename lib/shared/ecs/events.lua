local schema = require('lib.shared.ecs.schema')

local error = error
local select = select
local type = type
local move = table.move
local matchesType = schema.matches

---@class EcsChannel
---@field def EcsDef
---@field head integer
---@field low integer
---@field readers EcsReader[]
---@field [string] any[]

---@class EcsReader
---@field channel EcsChannel
---@field cursor integer
---@field enabled boolean
---@field count integer
---@field [string] any[]

local events = {}

---@param def EcsDef
---@return EcsChannel
function events.channel(def)
    local channel = { def = def, head = 0, low = 0, readers = {} }
    local columns = channel --[[@as table<string, any[]>]]
    local fields = def.fields
    for i = 1, #fields do
        columns[fields[i]] = {}
    end
    return channel
end

---@param def EcsDef
---@param ... any
function events.validate(def, ...)
    local fields = def.fields
    if select('#', ...) ~= #fields then
        error(('ecs emit: %s expects %d values, got %d'):format(def.name, #fields, select('#', ...)), 4)
    end
    for i = 1, #fields do
        local field = fields[i]
        local value = select(i, ...)
        if not matchesType(def.types[field], value) then
            error(('ecs emit: %s.%s expects %s, got %s'):format(def.name, field, def.types[field], type(value)), 4)
        end
    end
end

---@param channel EcsChannel
---@param strict boolean
---@param ... any
function events.push(channel, strict, ...)
    local fields = channel.def.fields
    if strict then
        events.validate(channel.def, ...)
    end

    local head = channel.head + 1
    channel.head = head
    local position = head - channel.low
    for i = 1, #fields do
        channel[fields[i]][position] = (select(i, ...))
    end
end

---@param channel EcsChannel
---@return EcsReader
function events.reader(channel)
    local reader = { channel = channel, cursor = channel.head, enabled = true, count = 0 }
    local columns = reader --[[@as table<string, any[]>]]
    local fields = channel.def.fields
    for i = 1, #fields do
        columns[fields[i]] = {}
    end
    channel.readers[#channel.readers + 1] = reader
    return reader
end

---@param reader EcsReader
---@param enabled boolean
function events.setEnabled(reader, enabled)
    reader.enabled = enabled
    if enabled then
        reader.cursor = reader.channel.head
    end
end

---@param reader EcsReader
---@param isAlive fun(entity: integer): boolean
function events.receive(reader, isAlive)
    local channel = reader.channel
    local def = channel.def
    local fields, types = def.fields, def.types
    local first, head, low = reader.cursor + 1, channel.head, channel.low
    local previous = reader.count
    local count = head - first + 1
    if count < 0 then count = 0 end

    for f = 1, #fields do
        local field = fields[f]
        local source, target = channel[field], reader[field]
        local isEntity = types[field] == 'entity'
        for i = 1, count do
            local value = source[first + i - 1 - low]
            if isEntity and value and not isAlive(value) then
                value = false
            end
            target[i] = value
        end
        for i = count + 1, previous do
            target[i] = nil
        end
    end

    reader.count = count
    reader.cursor = head
end

---@param channel EcsChannel
function events.compact(channel)
    if channel.head == channel.low then return end
    local readers = channel.readers
    local keep = channel.head
    for i = 1, #readers do
        local reader = readers[i]
        if reader.enabled and reader.cursor < keep then
            keep = reader.cursor
        end
    end

    local drop = keep - channel.low
    if drop <= 0 then return end

    local size = channel.head - channel.low
    local fields = channel.def.fields
    for f = 1, #fields do
        local column = channel[fields[f]]
        if drop < size then
            move(column, drop + 1, size, 1)
        end
        for i = size - drop + 1, size do
            column[i] = nil
        end
    end
    channel.low = keep
end

return events
