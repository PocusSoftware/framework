local rewards = require('addons.economy.server.rewards')
local dbStats = require('addons.economy.server.database.stats')
local dbXP = require('addons.economy.server.database.xp')

local getLicense = core.db.getLicense

lib.hook.on('game:reward', function(_, mode, player, kind, earned)
    local xp, money = rewards.award(mode, player, kind)
    earned.xp += xp
    earned.money += money
end)

lib.hook.on('game:death', function(_, mode, victim, killer)
    dbStats.AddPlayerDeath(victim, mode.group)
    if killer then
        dbStats.AddPlayerKill(killer, mode.group)
    end
end)

lib.hook.on('player:created', function(src)
    local license = getLicense(src)
    if not license then return end
    dbStats.createStats(license, GetPlayerName(src) or 'Unknown')
end)

lib.hook.on('player:dropped', function(src)
    dbStats.OnPlayerDropped(src)
end)

lib.hook.on('scoreboard:row', function(player, row)
    row.level = dbXP.GetLevel(dbXP.GetPlayerXP(player) or 0).level
end)

local dbMoney = require('addons.economy.server.database.money')

core.economy.isWallet = dbMoney.IsEconomy
core.economy.getMoney = dbMoney.GetPlayerMoney
core.economy.addMoney = dbMoney.AddPlayerMoney
core.economy.removeMoney = dbMoney.RemovePlayerMoney
core.economy.getXp = dbXP.GetPlayerXP
core.economy.addXp = dbXP.AddPlayerXP

exports('isWallet', core.economy.isWallet)
exports('getMoney', core.economy.getMoney)
exports('addMoney', core.economy.addMoney)
exports('removeMoney', core.economy.removeMoney)
exports('getXp', core.economy.getXp)
exports('addXp', core.economy.addXp)
