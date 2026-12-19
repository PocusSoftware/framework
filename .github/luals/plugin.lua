---@param chain string
---@return string
local function guarded(chain)
    local checks = {}
    local path = ''
    for part in chain:gmatch('[^?]+') do
        path = path .. part
        checks[#checks + 1] = path
    end
    return '(' .. table.concat(checks, ' and ') .. ')'
end

---@param fields string
---@param source string
---@return string
local function unpackFields(fields, source)
    local values = fields:gsub('[%a_][%w_]*', source .. '.%0')
    return 'local ' .. fields .. ' = ' .. values
end

---@param key string
---@return string
local function hash(key)
    local value = 0
    key = key:lower()
    for i = 1, #key do
        value = ((value + key:byte(i)) * 1025) & 0xffffffff
        value = value ~ (value >> 6)
    end
    value = (value * 9) & 0xffffffff
    return tostring(((value ~ (value >> 11)) * 32769) & 0xffffffff)
end

---@param uri string
---@param text string
function OnSetText(uri, text)
    local edits = {}
    for offset, line in text:gmatch('()([^\r\n]+)') do
        if not line:match('^%s*%-%-') then
            local function replace(first, last, value)
                edits[#edits + 1] = { start = offset + first - 1, finish = offset + last - 1, text = value }
            end
            local first, last, fields, source = line:find('^%s*local%s+([%w_, ]-)%s+in%s+([%w_%.]+)%s*$')
            if first then
                replace(line:find('local'), last, unpackFields(fields, source))
            else
                for pos in line:gmatch('%)()%?[%[%.]') do
                    replace(pos, pos, '')
                end
                for pos, chain in line:gmatch('()([%a_][%w_%.%[%]]*%?[%[%.][%w_%.%[%]%?]+)') do
                    replace(pos, pos + #chain - 1, guarded(chain))
                end
                for pos, key in line:gmatch('()`([%w_]+)`') do
                    replace(pos, pos + #key + 1, hash(key))
                end
            end
        end
    end
    if #edits > 0 then return edits end
end
