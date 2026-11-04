local Config = require('addons.economy.config.shared')

local BASE_XP <const> = Config.Progression.baseXp
local STEP_XP <const> = Config.Progression.stepXp

---@param level integer
---@return integer
local function levelFloor(level)
    local n = level - 1
    return n * BASE_XP + STEP_XP * n * (n - 1) // 2
end

---@param xp number
---@return integer
local function levelOf(xp)
    local level = 1
    while xp >= levelFloor(level + 1) do
        level += 1
    end
    return level
end

core.economy = {
    levelFloor = levelFloor,
    levelOf = levelOf,
}

return core.economy
