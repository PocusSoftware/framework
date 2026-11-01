--- Listens to core's hooks: pays rewards, counts kills and deaths per stats group, and keeps
--- the player record from first join to drop.

local rewards = require('addons.economy.server.rewards')
local dbStats = require('addons.economy.server.database.stats')
local dbXP = require('addons.economy.server.database.xp')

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
    local license = GetLicense(src)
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

--- Server side of `lib.economy`, for addons that spend or pay (e.g. the weapon shop).
lib.economy.isWallet = dbMoney.IsEconomy
lib.economy.getMoney = dbMoney.GetPlayerMoney
lib.economy.addMoney = dbMoney.AddPlayerMoney
lib.economy.removeMoney = dbMoney.RemovePlayerMoney
lib.economy.getXp = dbXP.GetPlayerXP
lib.economy.addXp = dbXP.AddPlayerXP
