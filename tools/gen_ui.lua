local path = 'fxmanifest.lua'
local source = assert(io.open(path, 'rb'))
---@type string
local manifest = assert(source:read('a'))
source:close()

local page = "ui_page 'addons/ui_modern/dist/index.html'"
local assets = "    'addons/ui_modern/dist/*',"
local newline = manifest:find('\r\n', 1, true) and '\r\n' or '\n'

---@param text string
---@param line string
---@return string
local function without(text, line)
    local first, last = text:find(newline .. line .. newline, 1, true)
    if not first then return text end
    return text:sub(1, first - 1) .. text:sub(last - #newline + 1)
end

---@type string
local updated = without(without(manifest, page .. newline), assets)
local index = io.open('addons/ui_modern/dist/index.html', 'rb')
if index then
    index:close()
    assert(not updated:match('%f[%w_]ui_page%f[^%w_]'), 'Another ui_page is already configured')
    local first, last = updated:find(newline .. 'files {' .. newline, 1, true)
    assert(first and last, 'Missing files block in fxmanifest.lua')
    updated = updated:sub(1, first - 1) .. newline .. page .. newline ..
      updated:sub(first, last) .. assets .. newline .. updated:sub(last + 1)
end

if updated ~= manifest then
    local output = assert(io.open(path, 'wb'))
    assert(output:write(updated))
    assert(output:close())
end
