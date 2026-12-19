local lib = _G.lib

---Build a membership set from an array.
---@generic T
---@param values T[]
---@return table<T, true>
function lib.set(values)
    ---@type table<any, true>
    local result = {}
    for i = 1, #values do
        result[values[i]] = true
    end
    return result
end

---Index rows by a required field. The last row wins for duplicate keys.
---@generic T: table
---@param rows T[]
---@param field string
---@return table<any, T>
function lib.indexBy(rows, field)
    ---@type table<any, table>
    local result = {}
    for i = 1, #rows do
        local row = rows[i]
        ---@type string|integer|boolean
        local key = row[field]
        if key == nil then error(('indexBy: row %d has no field %s'):format(i, field), 2) end
        result[key] = row
    end
    return result
end

---Live, shallow view of a plain table. Nested values are shared.
---@generic T: table
---@param data T
---@param message? string
---@return T
function lib.readonly(data, message)
    local function step(_, key)
        return next(data, key)
    end

    return setmetatable({}, {
        __index = data,
        __newindex = function(_, key)
            error(('%s (key %s)'):format(message or 'cannot modify read-only table', tostring(key)), 2)
        end,
        __len = function() return #data end,
        __pairs = function() return step, nil, nil end,
        __metatable = false,
    })
end
