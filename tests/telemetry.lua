--- Tests lib/client/telemetry.lua and server/telemetry.lua with stubbed natives.
--- Run from the resource root: lua tests/telemetry.lua
local schemas <const> = dofile('shared/netevents.lua')

local now = 100000
local trace = {}
local state

--- Fresh stubs, then runs the file as the client or the server.
local function load(path, isServer)
    state = { handlers = {}, commands = {}, threads = {}, timeouts = {}, sent = {}, events = {}, listeners = {} }
    _G.lib = { isServer = isServer }
    _G.json = { encode = function() return '{"code":42}' end }
    _G.Citizen = { Trace = function(text) trace[#trace + 1] = text end }
    _G.GetCurrentResourceName = function() return 'gamemode_x' end
    _G.GetGameTimer = function() return now end
    _G.GetInvokingResource = function() return nil end
    _G.GetPlayerName = function() return 'tester' end
    _G.AddEventHandler = function(name, fn) state.handlers[name] = fn end
    _G.RegisterNetEvent = function(name, fn) if fn then state.handlers[name] = fn end end
    _G.RegisterCommand = function(name, fn) state.commands[name] = fn end
    _G.CreateThread = function(fn) state.threads[#state.threads + 1] = fn end
    _G.SetTimeout = function(_, fn) state.timeouts[#state.timeouts + 1] = fn end
    _G.TriggerServerEvent = function(name, payload) state.sent[#state.sent + 1] = { name, payload } end
    _G.TriggerEvent = function(name, payload) state.events[#state.events + 1] = { name, payload } end
    _G.RegisterConsoleListener = function(fn) state.listeners[#state.listeners + 1] = fn end
    package.loaded['shared.netevents'] = nil
    dofile('lib/shared/netevent.lua')
    dofile('lib/shared/netnames.lua')
    dofile(path)
end

-- Client: the wire name matches the schema, and handlers keep working.
load('lib/client/telemetry.lua', false)
local EVENT <const> = schemas.server.CLIENT_ERROR.name

local returned
RegisterNetEvent('x:event', function(a, b) returned = a + b end)
state.handlers['x:event'](1, 2)
assert(returned == 3, 'a wrapped handler must still run with its arguments')

RegisterCommand('boom', function() error('deliberate') end)
state.commands.boom()
assert(#state.sent == 1 and state.sent[1][1] == EVENT, 'a failing command must report on the schema event name')
assert(state.sent[1][2].resource == 'gamemode_x', 'the report must name the current resource')
assert(state.sent[1][2].trace:find('deliberate', 1, true), 'the report must carry the error text')

now = now + 10
state.commands.boom()
assert(#state.sent == 1, 'a second error inside the cooldown must not be sent')

now = now + 2000
RegisterCommand('table', function() error({ code = 42 }) end)
state.commands.table()
assert(#state.sent == 2 and state.sent[2][2].trace:find('{"code":42}', 1, true), 'a table error must be sent as JSON')

SetTimeout(10, function() error('late') end)
now = now + 2000
state.timeouts[1]()
assert(#state.sent == 3, 'a failing SetTimeout callback must report')

CreateThread(function() error('thread') end)
now = now + 2000
state.threads[1]()
assert(#state.sent == 4, 'a failing thread must report')

-- Server: client reports are validated, throttled per player and emitted.
load('server/telemetry.lua', true)
_G.source = 7
local handler <const> = state.handlers[EVENT]
handler({ resource = 'gamemode_x', trace = 'boom' })
assert(#state.events == 1 and state.events[1][1] == 'pocus_framework:telemetry:error', 'a client report must be emitted')
assert(state.events[1][2].side == 'client' and state.events[1][2].source == 7, 'the entry must name the side and player')

handler({ resource = 'gamemode_x', trace = 'boom' })
assert(#state.events == 1, 'a second report from the same player inside the cooldown must be dropped')

handler({ resource = 5, trace = 'boom' })
assert(#state.events == 1, 'a bad payload must not be emitted')

-- Server console: errors are found, their stack attached, and other output ignored.
local listen <const> = state.listeners[1]
now = now + 5000
listen('script:gamemode_x', '^1SCRIPT ERROR: @gamemode_x/server.lua:3: oops^7\n')
listen('script:gamemode_x', '^3> frame^7 (^5server.lua^7:3)\n')
state.timeouts[#state.timeouts]()
local entry <const> = state.events[#state.events][2]
assert(entry.side == 'server' and entry.resource == 'gamemode_x', 'a console error must be emitted for its resource')
assert(entry.trace:find('oops', 1, true) and entry.trace:find('> frame', 1, true), 'the stack must be attached to the error')
assert(not entry.trace:find('\27', 1, true) and not entry.trace:find('%^1'), 'color codes must be stripped')

local count <const> = #state.events
listen('script:gamemode_x', 'just a print\n')
listen('script:gamemode_x:warning', 'SCRIPT ERROR: a warning channel\n')
listen('citizen-server-impl', 'SCRIPT ERROR: not a script channel\n')
listen('script:gamemode_x', '^1[client error] tester (7) in gamemode_x^7\nSCRIPT ERROR: relayed\n')
now = now + 5000
state.timeouts[#state.timeouts]()
assert(#state.events == count, 'prints, warnings, other channels and our own client report must be ignored')

print('telemetry ok')
