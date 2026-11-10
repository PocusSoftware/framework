local modes = require('core.server.gamemodes.modes')
local dbModeData = require('core.server.database.modedata')
local dbSkinmenu = require('core.server.database.skinmenu')
local identity = require('core.server.identity')

local xpcall = xpcall
local traceback = debug.traceback
local Trace = Citizen.Trace

---@param step string
---@param fn fun(...)
---@param ... any
local function run(step, fn, ...)
    local ok, err = xpcall(fn, traceback, ...)
    if not ok then
        Trace(('^1[playerDropped] %s failed: %s^7'):format(step, err) .. '\n')
    end
end

---@param src integer
local function unloadPersistence(src)
    local license = identity.getLicense(src)
    if not license then return end
    dbModeData.unload(license)
    dbSkinmenu.unload(license)
end

---@param src integer
local function removePlayer(src)
    identity.forget(src)
    lib.emitClient(-1, lib.CLIENT_EVENT.PLAYER_REMOVED, { serverId = src })
end

AddEventHandler('playerDropped', function()
    local src = source
    run('leave', modes.leave, src)
    run('hook', lib.hook.emit, 'player:dropped', src)
    run('persistence', unloadPersistence, src)
    run('identity', removePlayer, src)
end)
