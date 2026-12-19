local dbEvents = require('addons.economy.server.events')
local dbMoney = require('addons.economy.server.database.money')
local dbXP = require('addons.economy.server.database.xp')

---@class RewardRange
---@field min integer
---@field max integer

---@class Reward
---@field xp RewardRange?
---@field money RewardRange? Paid only when the mode has a wallet.

---@class EconomyModeConfig
---@field wallet string?
---@field rewards { kill?: Reward, win?: Reward }?

---@class GameModeExtensions
---@field economy EconomyModeConfig?

---@type table<integer, table<integer, { xp: integer, money: integer }>>
local earned = {}

lib.hook.on('gamemode:registered', function(mode, data)
    ---@cast data {economy?: string, rewards?: {kill?: Reward, win?: Reward}}
    if not mode.extensions.economy and (data.economy or data.rewards) then
        mode.extensions.economy = { wallet = data.economy, rewards = data.rewards }
    end
end)

---@param mode GameMode
---@return string?
local function walletFor(mode)
    return mode.extensions.economy?.wallet
end

---@param range RewardRange?
---@param multiplier number
---@return integer
local function roll(range, multiplier)
    if range == nil then return 0 end

    return math.floor(math.random(range.min, range.max) * multiplier)
end

---@param gameId integer
---@param mode GameMode
---@param player integer
---@param kind 'kill'|'win'
local function award(gameId, mode, player, kind)
    local config = mode.extensions.economy
    local reward = config and config.rewards and config.rewards[kind]
    if not reward then return end

    local xp = roll(reward.xp, dbEvents.getXPMultiplier())
    if xp <= 0 or not dbXP.AddPlayerXP(player, xp) then xp = 0 end

    local money = 0
    local wallet = walletFor(mode)
    if wallet then
        money = roll(reward.money, dbEvents.getMoneyMultiplier())
        if money <= 0 or not dbMoney.AddPlayerMoney(player, wallet, money) then money = 0 end
    end
    if xp == 0 and money == 0 then return end

    local players = earned[gameId] or {}
    earned[gameId] = players
    local total = players[player] or { xp = 0, money = 0 }
    players[player] = total
    total.xp += xp
    total.money += money
end

lib.hook.on('game:death', function(gameId, mode, _, killer)
    if killer then award(gameId, mode, killer, 'kill') end
end)

lib.hook.on('game:won', function(gameId, mode, winner)
    award(gameId, mode, winner, 'win')
end)

lib.hook.on('game:result', function(gameId, _, player, extensions)
    local players = earned[gameId]
    local total = players and players[player]
    if total then
        extensions.economy = { xp = total.xp, money = total.money }
    end
end)

lib.hook.on('game:playerLeft', function(gameId, _, player)
    local players = earned[gameId]
    if players then players[player] = nil end
end)

lib.hook.on('game:destroyed', function(gameId)
    earned[gameId] = nil
end)

return {
    walletFor = walletFor,
}
