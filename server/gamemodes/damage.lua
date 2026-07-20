local HEAD_BONE_ID <const> = 0x796E

---@param ped number
---@param hitComponent number?
---@return boolean
local function isHeadshot(ped, hitComponent)
    if hitComponent == nil then
        return false
    end

    return hitComponent == GetPedBoneIndex(ped, HEAD_BONE_ID)
end

return {
    isHeadshot = isHeadshot,
}
