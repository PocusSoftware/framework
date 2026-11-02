
local games = require('core.server.gamemodes.games')
local modes = require('core.server.gamemodes.modes')
local functions = require('core.server.database.functions')

lib.game = games

lib.gamemode = modes

lib.db = {
    scheduleFlush = functions.scheduleFlush,
    iterateKvp = functions.iterateKvp,
    getPermanentId = functions.GetPermanentId,
    getSourceFromPermanentId = functions.GetSourceFromPermanentId,
}
