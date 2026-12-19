local MANIFEST <const> = 'fxmanifest.lua'
local BEGIN <const> = '-- BEGIN generated audio mounts (tools/gen_audio.lua)'
local END_MARKER <const> = '-- END generated audio mounts'

---@type table<string, boolean>, table<string, boolean>
local banks, sounds = {}, {}
local files = assert(io.popen([[find -L addons -name .git -prune -o -type f -path 'addons/*/audio/*' -print]]))
for path in files:lines() do
    ---@cast path string
    local bank = path:match('^(addons/[^/]+/audio/.+)/[^/]+%.awc$')
    local sound = path:match('^(addons/[^/]+/audio/[^/]+%.dat)54%.rel$')
    if bank then
        banks[bank] = true
    elseif sound then
        sounds[sound] = true
    elseif path:match('^addons/[^/]+/audio/[^/]+%.awc$') then
        error('place wave packs in a bank subdirectory: ' .. path)
    end
end
assert(files:close(), 'failed to enumerate add-on audio')

local lines = { BEGIN }
---@param kind string
---@param paths table<string, boolean>
local function appendMounts(kind, paths)
    ---@type string[]
    local sorted = {}
    for path in pairs(paths) do
        assert(not path:find("[*'\\%c]"), 'unsupported audio path: ' .. path)
        sorted[#sorted + 1] = path
    end
    table.sort(sorted)
    for _, path in ipairs(sorted) do
        lines[#lines + 1] = ("data_file '%s' '%s'"):format(kind, path)
    end
end

appendMounts('AUDIO_WAVEPACK', banks)
appendMounts('AUDIO_SOUNDDATA', sounds)
lines[#lines + 1] = END_MARKER

local source = assert(io.open(MANIFEST, 'rb'))
---@type string
local manifest = assert(source:read('a'))
source:close()
local first, beginEnd = assert(manifest:find(BEGIN, 1, true))
local _, last = assert(manifest:find(END_MARKER, beginEnd + 1, true))
local newline = manifest:find('\r\n', 1, true) and '\r\n' or '\n'
local updated = manifest:sub(1, first - 1) .. table.concat(lines, newline) .. manifest:sub(last + 1)
if updated ~= manifest then
    local target = assert(io.open(MANIFEST, 'wb'))
    assert(target:write(updated))
    assert(target:close())
end
