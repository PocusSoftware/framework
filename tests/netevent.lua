--- Tests lib.validate and lib.onServer from lib/server/netevent.lua with stubbed natives.
--- Run from the resource root: lua tests/netevent.lua
local handlers = {}
local invokingResource

_G.lib = {}
_G.RegisterNetEvent = function(name, handler) handlers[name] = handler end
_G.GetInvokingResource = function() return invokingResource end
_G.print = function() end
dofile('lib/server/netevent.lua')

local fields <const> = { target = 'integer', note = 'string?' }
local cases <const> = {
    { { target = 4 }, true },
    { { target = 4, note = 'hi' }, true },
    { { target = '4' }, false, 'target must be integer' },
    { { target = 4.5 }, false, 'target must be integer' },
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

assert(not pcall(lib.onServer, 'pocus_framework:server:unknown', function() end),
    'registering an event without a schema must fail')

-- Every schema entry must register, so a typo in a field type fails here instead of at runtime.
for name in pairs(require('server.netevents')) do
    lib.onServer(name, function() end)
end

io.write('netevent tests passed\n')
