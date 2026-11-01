--- The level formula, shared so the HUD draws the same levels the server stores.

local Config = require('addons.economy.shared.config')

local BASE_XP <const> = Config.Progression.baseXp
local STEP_XP <const> = Config.Progression.stepXp

--- Total XP needed to reach `level`.
---@param level integer
---@return integer
local function levelFloor(level)
    local n = level - 1
    return n * BASE_XP + STEP_XP * n * (n - 1) // 2
end

--- The level a total of `xp` reaches.
---@param xp number
---@return integer
local function levelOf(xp)
    local level = 1
    while xp >= levelFloor(level + 1) do
        level += 1
    end
    return level
end

--- The level formula on `lib.economy`, for UI packs that draw levels without depending on
--- this addon: they check `lib.economy` first.
lib.economy = {
    levelFloor = levelFloor,
    levelOf = levelOf,
}

return lib.economy
