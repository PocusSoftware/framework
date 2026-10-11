--- Tests that lib.callback.register (server side of lib/shared/callback.lua) checks
--- arguments and still answers rejected calls. Run from the resource root: lua tests/callback.lua
local handlers, sent = {}, {}

_G.lib = { isServer = true }
_G.Citizen = { Await = function() end }
_G.SetTimeout = function() return 0 end
_G.ClearTimeout = function() end
_G.RegisterNetEvent = function(name, handler) handlers[name] = handler end
_G.TriggerClientEvent = function(...) sent[#sent + 1] = table.pack(...) end
_G.GetInvokingResource = function() end
_G.print = function() end
dofile('lib/shared/netevent.lua')
dofile('lib/shared/netnames.lua')
dofile('lib/shared/callback.lua')

local calls = 0
lib.callback.register(lib.CALLBACK.PURCHASE_WEAPON, function(_, weaponHash)
    calls = calls + 1
    return weaponHash == 'weapon_pistol'
end)
local request <const> = handlers['__pocus_framework:callbackRequest:pocus_framework:purchaseWeapon']
_G.source = 3

request('nonce-1', 'weapon_pistol')
local reply = sent[#sent]
assert(calls == 1, 'valid args must reach the callback')
assert(reply[1] == '__pocus_framework:callbackResponse' and reply[2] == 3 and reply[3] == 'nonce-1'
    and reply[4] == true and reply[5] == true, 'valid call must answer with the callback result')

request('nonce-2', 42)
reply = sent[#sent]
assert(calls == 1, 'invalid args must not reach the callback')
assert(reply[3] == 'nonce-2' and reply[4] == false and reply[5] == 'invalid arguments',
    'invalid call must still be answered, or the client waits for the timeout')

assert(not pcall(lib.callback.register, 'pocus_framework:unknown', function() end),
    'registering a callback without a schema must fail')

io.write('callback tests passed\n')
