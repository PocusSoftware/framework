local HEAD_BONE_ID <const> = 0x796E

---@param hitComponent number?
---@return boolean
local function isHeadshot(hitComponent)
    return hitComponent == HEAD_BONE_ID
end

return {
    isHeadshot = isHeadshot,
}
