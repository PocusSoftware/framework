local dbEvents = require('server.events')
local dbMoney = require('server.database.money')
local dbXP = require('server.database.xp')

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
---@param player string|integer
---@param kind 'kill'|'win'
local function award(mode, player, kind)
    local reward = mode.rewards and mode.rewards[kind]
    if reward == nil then return end

    local xp = roll(reward.xp, dbEvents.getXPMultiplier())
    if xp > 0 then
        dbXP.AddPlayerXP(player, xp)
    end

    local economy = mode.economy
    if economy then
        local money = roll(reward.money, dbEvents.getMoneyMultiplier())
        if money > 0 then
            dbMoney.AddPlayerMoney(player, economy, money)
        end
    end
end

return {
    award = award,
}
