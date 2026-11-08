local Config = require('addons.prophunt.config.shared')

local PROPHUNT <const> = Config.Prophunt

local util = {}

---@param serverId integer
---@return string
function util.playerName(serverId)
    return GetPlayerName(GetPlayerFromServerId(serverId))
end

---@return vector3 from, vector3 direction of the gameplay camera
local function cameraRay()
    local rotation = GetGameplayCamRot(2)
    local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
    return GetFinalRenderedCamCoord(), vec3(-math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch))
end

---@param distance number
---@param flags integer
---@return boolean hit, vector3 coords, integer entity
function util.castCameraRay(distance, flags)
    local from, direction = cameraRay()
    local to = from + direction * distance
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags, lib.cache.ped, 4)
    local _, hit, coords, _, entity = GetShapeTestResult(handle)
    return hit == true or hit == 1, coords, entity
end

---@param position vector3
---@return boolean
function util.isOutside(position)
    return #(position.xy - PROPHUNT.center.xy) > PROPHUNT.radius
end

return util
