---@param version string
---@return number[]?
local function parseVersion(version)
    local major, minor, patch = version:match('^(%d+)%.(%d+)%.(%d+)$')
    if not major then return end
    return { tonumber(major), tonumber(minor), tonumber(patch) }
end

---@param a number[]
---@param b number[]
---@return integer -1, 0 or 1
local function compareVersions(a, b)
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] < b[i] and -1 or 1 end
    end
    return 0
end

return { parse = parseVersion, compare = compareVersions }
