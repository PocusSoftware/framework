--- Tests lib.validate, lib.onServer and lib.callbackValidator from lib/server/netevent.lua
--- with stubbed natives, and that every server event and callback has a schema.
--- Run from the resource root: lua tests/netevent.lua
local handlers = {}
local invokingResource

_G.lib = {}
_G.RegisterNetEvent = function(name, handler) handlers[name] = handler end
_G.GetInvokingResource = function() return invokingResource end
_G.print = function() end
dofile('lib/server/netevent.lua')

local schemas <const> = require('server.netevents')

local fields <const> = { target = 'integer', note = 'string?', hash = 'string|number?' }
local cases <const> = {
    { { target = 4 }, true },
    { { target = 4, note = 'hi', hash = 7 }, true },
    { { target = 4, hash = 'weapon_pistol' }, true },
    { { target = '4' }, false, 'target must be integer' },
    { { target = 4.5 }, false, 'target must be integer' },
    { { target = 4, hash = true }, false, 'hash must be string|number?' },
    { {}, false, 'missing target' },
    { { target = 1, extra = 2 }, false, 'unexpected field extra' },
    { 'text', false, 'payload is not a table' },
}

for i, case in ipairs(cases) do
    local ok, reason = lib.validate(fields, case[1])
    assert(ok == case[2] and reason == case[3],
        ('case %d: got %s, %s'):format(i, tostring(ok), tostring(reason)))
end

local received
lib.onServer('pocus_framework:server:setCustomBucket', function(src, payload) received = { src, payload.bucket } end)
local handler <const> = handlers['pocus_framework:server:setCustomBucket']

_G.source = 7
handler({ bucket = 17 })
assert(received and received[1] == 7 and received[2] == 17, 'valid payload must reach the handler')

received = nil
handler({ bucket = '17' })
assert(received == nil, 'invalid payload must not reach the handler')

invokingResource = 'other_resource'
handler({ bucket = 17 })
assert(received == nil, 'same-side triggers must not reach the handler')
invokingResource = nil

received = nil
lib.onServer('pocus_framework:server:playerDied', function(src) received = src end)
handlers['pocus_framework:server:playerDied']({})
assert(received == 7, 'an empty payload must reach a handler with no fields')

assert(not pcall(lib.onServer, 'pocus_framework:server:unknown', function() end),
    'registering an event without a schema must fail')

local check <const> = lib.callbackValidator('pocus_framework:purchaseAttachment')
assert(check('weapon_pistol', 'scope', 'COMPONENT_AT_SCOPE_MACRO'), 'valid callback args must pass')
assert(check('weapon_pistol', 'scope', -1), 'union arg must accept its second type')
assert(not check('weapon_pistol', 'scope'), 'a missing callback arg must fail')
assert(not check('weapon_pistol', 'scope', true), 'a wrong callback arg type must fail')
assert(not check('weapon_pistol', 'scope', -1, 500), 'extra callback args must fail')
assert(lib.callbackValidator('pocus_framework:server:GetPlayers')(), 'a callback without args takes none')
assert(not pcall(lib.callbackValidator, 'pocus_framework:unknown'), 'a callback without a schema must fail')

-- Every schema entry must load, so a typo in a type fails here instead of at runtime.
for name in pairs(schemas.events) do lib.onServer(name, function() end) end
for name in pairs(schemas.callbacks) do lib.callbackValidator(name) end

-- Every registration in server/ must have a schema entry, or the resource fails to start.
local pipe <const> = assert(io.popen('find server -name "*.lua"'))
for path in pipe:lines() do
    local source <const> = assert(io.open(path)):read('a')
    for name in source:gmatch("lib%.onServer%(%s*'([^']+)'") do
        assert(schemas.events[name], ('%s: lib.onServer(%q) has no schema'):format(path, name))
    end
    for name in source:gmatch("lib%.callback%.register%(%s*'([^']+)'") do
        assert(schemas.callbacks[name], ('%s: lib.callback.register(%q) has no schema'):format(path, name))
    end
end
pipe:close()

io.write('netevent tests passed\n')
