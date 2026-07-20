-- SKEL_Head bone tag; weaponDamageEvent's hitComponent is already a bone tag,
-- not a bone index, so no lookup is needed (GetPedBoneIndex is client-only anyway).
local HEAD_BONE_ID <const> = 0x796E

---@param hitComponent number?
---@return boolean
local function isHeadshot(hitComponent)
    return hitComponent == HEAD_BONE_ID
end

return {
    isHeadshot = isHeadshot,
}
