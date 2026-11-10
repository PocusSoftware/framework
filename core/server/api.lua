
local games = require('core.server.gamemodes.games')
local modes = require('core.server.gamemodes.modes')
local functions = require('core.server.database.functions')
local identity = require('core.server.identity')

core.game = games

core.gamemode = modes

core.db = {
    scheduleFlush = functions.scheduleFlush,
    iterateKvp = functions.iterateKvp,
    getLicense = identity.getLicense,
    getPermanentId = identity.getPermanentId,
    getSourceFromPermanentId = identity.getSourceFromPermanentId,
}
