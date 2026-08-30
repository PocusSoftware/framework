---@alias PocusSpawnPoints vector4 | vector4[] | vector4[][]

---@param spawnPoints PocusSpawnPoints?
---@param index integer
---@return vector4?
local function resolve(spawnPoints, index)
    if spawnPoints == nil then
        return nil
    end

    if type(spawnPoints) == 'vector4' then
        return spawnPoints
    end

    if type(spawnPoints[1]) == 'vector4' then
        return spawnPoints[((index - 1) % #spawnPoints) + 1]
    end

    ---@cast spawnPoints vector4[][]
    local teamCount = #spawnPoints
    local team = spawnPoints[((index - 1) % teamCount) + 1]
    local slot = math.floor((index - 1) / teamCount) + 1
    return team[((slot - 1) % #team) + 1]
end

return {
    resolve = resolve,
}
