local dbEvents = require('addons.economy.server.events')
local dbMoney = require('addons.economy.server.database.money')
local dbXP = require('addons.economy.server.database.xp')

---@param range RewardRange?
---@param multiplier number
---@return integer
local function roll(range, multiplier)
    if range == nil then return 0 end

    return math.floor(math.random(range.min, range.max) * multiplier)
end

--- Pays the mode's `kill` or `win` reward. Money goes into the mode's wallet, so modes
--- without an `economy` only pay XP. The double event multiplies both.
---@param mode GameMode
---@param player integer
---@param kind 'kill'|'win'
---@return integer xp, integer money what was paid
local function award(mode, player, kind)
    local reward = mode.rewards and mode.rewards[kind]
    if reward == nil then return 0, 0 end

    local xp = roll(reward.xp, dbEvents.getXPMultiplier())
    if xp > 0 then
        dbXP.AddPlayerXP(player, xp)
    end

    local money = 0
    local economy = mode.economy
    if economy then
        money = roll(reward.money, dbEvents.getMoneyMultiplier())
        if money > 0 then
            dbMoney.AddPlayerMoney(player, economy, money)
        end
    end

    return xp, money
end

return {
    award = award,
}
