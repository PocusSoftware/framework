--- Tests lib/shared/netevent.lua on both sides with stubbed natives, and that every net
--- event and callback in client/ and server/ goes through the typed API with a known name.
--- Run from the resource root: lua tests/netevent.lua
local schemas <const> = dofile('shared/netevents.lua')

--- Loads the module fresh as the server or the client and returns what it registered.
local function load(isServer)
    local state = { handlers = {}, sent = {} }
    _G.lib = { isServer = isServer }
    _G.RegisterNetEvent = function(name, handler) state.handlers[name] = handler end
    _G.GetInvokingResource = function() return state.invokingResource end
    _G.TriggerClientEvent = function(...) state.sent[#state.sent + 1] = table.pack(...) end
    _G.TriggerServerEvent = function(...) state.sent[#state.sent + 1] = table.pack(...) end
    _G.print = function() end
    package.loaded['shared.netevents'] = nil
    dofile('lib/shared/netevent.lua')
    dofile('lib/shared/netnames.lua')
    return state
end

-- lib.validate: type strings, unions, optional fields and nested objects, with paths.
load(true)
local fields <const> = { target = 'integer', note = 'string?', hash = 'string|number?', pos = { x = 'number', y = 'number?' } }
local cases <const> = {
    { { target = 4, pos = { x = 1 } }, true },
    { { target = 4, note = 'hi', hash = 7, pos = { x = 1, y = 2 } }, true },
    { { target = '4', pos = { x = 1 } }, false, 'payload.target must be integer' },
    { { target = 4.5, pos = { x = 1 } }, false, 'payload.target must be integer' },
    { { target = 4, hash = true, pos = { x = 1 } }, false, 'payload.hash must be string|number?' },
    { { pos = { x = 1 } }, false, 'missing payload.target' },
    { { target = 4 }, false, 'payload.pos must be a table' },
    { { target = 4, pos = { x = 'a' } }, false, 'payload.pos.x must be number' },
    { { target = 4, pos = { x = 1, z = 3 } }, false, 'unexpected field payload.pos.z' },
    { { target = 1, pos = { x = 1 }, extra = 2 }, false, 'unexpected field payload.extra' },
    { 'text', false, 'payload must be a table' },
}
for i, case in ipairs(cases) do
    local ok, reason = lib.validate(case[1], fields, 'payload')
    assert(ok == case[2] and reason == case[3], ('case %d: got %s, %s'):format(i, tostring(ok), tostring(reason)))
end
assert(lib.validate(nil, 'string?'), 'an optional nil value must pass')
assert(select(2, lib.validate(nil, 'string')) == 'missing value', 'path defaults to value')

-- Server side: lib.onServer and lib.emitClient.
local server = load(true)
local received
lib.onServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, function(src, payload) received = { src, payload.bucket } end)
local bucketHandler <const> = server.handlers[lib.SERVER_EVENT.SET_CUSTOM_BUCKET]

_G.source = 7
bucketHandler({ bucket = 17 })
assert(received and received[1] == 7 and received[2] == 17, 'valid payload must reach the handler')

received = nil
bucketHandler({ bucket = '17' })
assert(received == nil, 'invalid payload must not reach the handler')

server.invokingResource = 'other_resource'
bucketHandler({ bucket = 17 })
assert(received == nil, 'same-side triggers must not reach the handler')
server.invokingResource = nil

lib.onServer(lib.SERVER_EVENT.PLAYER_DIED, function(src) received = src end)
server.handlers[lib.SERVER_EVENT.PLAYER_DIED]({})
assert(received == 7, 'an empty payload must reach a handler with no fields')

assert(not pcall(lib.onServer, 'pocus_framework:server:unknown', function() end), 'unknown server event must fail')

lib.emitClient(-1, lib.CLIENT_EVENT.PLAYER_REMOVED, { serverId = 3 })
local sent = server.sent[#server.sent]
assert(sent[1] == lib.CLIENT_EVENT.PLAYER_REMOVED and sent[2] == -1 and sent[3].serverId == 3, 'emitClient must send name, target, payload')
local count <const> = #server.sent
assert(not pcall(lib.emitClient, 1, lib.CLIENT_EVENT.PLAYER_REMOVED, { serverId = 'x' }), 'emitClient must error on a bad payload')
assert(#server.sent == count, 'a bad payload must not be sent')

-- Callback arguments.
local check <const> = lib.callbackValidator(lib.CALLBACK.PURCHASE_ATTACHMENT)
assert(check('weapon_pistol', 'scope', 'COMPONENT_AT_SCOPE_MACRO'), 'valid callback args must pass')
assert(check('weapon_pistol', 'scope', -1), 'union arg must accept its second type')
assert(select(2, check('weapon_pistol', 'scope')) == 'missing args.attachmentHash', 'missing arg must fail with its name')
assert(not check('weapon_pistol', 'scope', true), 'a wrong callback arg type must fail')
assert(select(2, check('weapon_pistol', 'scope', -1, 500)) == 'too many arguments', 'extra callback args must fail')
assert(lib.callbackValidator(lib.CALLBACK.GET_PLAYERS)(), 'a callback without args takes none')
assert(not pcall(lib.callbackValidator, 'pocus_framework:unknown'), 'unknown callback must fail')
for _, entry in pairs(schemas.callbacks) do lib.callbackValidator(entry.name) end

-- Client side: lib.onClient and lib.emitServer.
local client = load(false)
lib.onClient(lib.CLIENT_EVENT.MONEY_UPDATED, function(payload) received = payload.money end)
client.handlers[lib.CLIENT_EVENT.MONEY_UPDATED]({ money = 50 })
assert(received == 50, 'onClient must pass the payload to the handler')
client.invokingResource = 'other_resource'
client.handlers[lib.CLIENT_EVENT.MONEY_UPDATED]({ money = 60 })
assert(received == 50, 'onClient must drop same-side triggers')
assert(not pcall(lib.onClient, 'pocus_framework:client:unknown', function() end), 'unknown client event must fail')

lib.emitServer(lib.SERVER_EVENT.PLAYER_DIED, {})
assert(client.sent[#client.sent][1] == lib.SERVER_EVENT.PLAYER_DIED, 'emitServer must send the event')
assert(not pcall(lib.emitServer, 'pocus_framework:server:unknown', {}), 'emitServer of an unknown event must fail')

-- Call sites: names only through the enums, raw pocus events only inside lib/, and every
-- enum key used must exist, so a typo fails here instead of breaking the resource.
local RAW_NAME_CALLS <const> = {
    "lib%.onServer%(%s*'", "lib%.emitServer%(%s*'", "lib%.onClient%(%s*'", "lib%.emitClient%([^,]+,%s*'",
    "lib%.callback%.register%(%s*'", "lib%.callback%.await%(%s*'", "lib%.callback%.trigger%(%s*'", "lib%.callback%(",
}
-- The other side's functions don't exist there; lib's __index fallback would make the call a silent no-op.
local WRONG_SIDE <const> = { client = { 'lib%.onServer%(', 'lib%.emitClient%(' }, server = { 'lib%.onClient%(', 'lib%.emitServer%(' } }
local RAW_EVENT_CALLS <const> = { "RegisterNetEvent%(%s*'pocus_framework", "TriggerClientEvent%(%s*'pocus_framework", "TriggerServerEvent%(%s*'pocus_framework" }
local ENUMS <const> = { SERVER_EVENT = schemas.server, CLIENT_EVENT = schemas.client, CALLBACK = schemas.callbacks }

local pipe <const> = assert(io.popen('find client server -name "*.lua"'))
for path in pipe:lines() do
    local source <const> = assert(io.open(path)):read('a')
    for _, pattern in ipairs(RAW_NAME_CALLS) do
        assert(not source:find(pattern), ('%s: use the lib enums, not a raw name (%s)'):format(path, pattern))
    end
    for _, pattern in ipairs(WRONG_SIDE[path:match('^(%a+)/')]) do
        assert(not source:find(pattern), ('%s: %s does not exist on this side'):format(path, pattern))
    end
    for _, pattern in ipairs(RAW_EVENT_CALLS) do
        assert(not source:find(pattern), ('%s: use lib.onServer/onClient/emitServer/emitClient (%s)'):format(path, pattern))
    end
    for enum, key in source:gmatch('lib%.([%u_]+)%.([%u_]+)') do
        if ENUMS[enum] then
            assert(ENUMS[enum][key], ('%s: lib.%s.%s is not in shared/netevents.lua'):format(path, enum, key))
        end
    end
end
pipe:close()

io.write('netevent tests passed\n')
