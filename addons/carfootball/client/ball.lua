local config = require('addons.carfootball.config.shared')
local field = require('addons.carfootball.shared.field')

local FIELD <const> = config.CarFootball
local BALL_HASH <const> = math.floor(joaat(FIELD.ball))
local HALF_LENGTH <const> = field.HALF_LENGTH
local HALF_WIDTH <const> = FIELD.fieldWidth / 2
local HALF_GOAL <const> = field.HALF_GOAL
local GOAL_BACK <const> = HALF_LENGTH + FIELD.goalDepth
local CONTROL_MARGIN <const> = 3.0 ---@type number metres closer than everyone else before taking the ball over
local CLOSEST_INTERVAL <const> = 250 ---@type integer ms between `isClosestToBall` checks
local RESOLVE_INTERVAL <const> = 1000
local GOAL_HEIGHT <const> = FIELD.goalHeight
local FX <const>, FY <const> = field.FORWARD.x, field.FORWARD.y
local RX <const>, RY <const> = field.RIGHT.x, field.RIGHT.y
local CX <const>, CY <const>, CZ <const> = FIELD.center.x, FIELD.center.y, FIELD.center.z

---@type integer? the ball entity this client last set up after taking it over
local controlledBall
---@type number metres from the ball's middle to its surface
local ballRadius = 0.0
---@type number game timer of the next `isClosestToBall` check
local nextClosestCheck = 0

local ball = {
    HASH = BALL_HASH,
}

---@type integer?
local cachedNetId
local cachedEntity = 0
local resolveAt = 0

---@param netId integer?
---@return integer? ball entity, nil while it is not in play or not in scope yet
local function getBall(netId)
    if netId == nil then
        cachedNetId = nil
        return nil
    end

    local now = GetGameTimer()
    if netId == cachedNetId and now < resolveAt and DoesEntityExist(cachedEntity) then
        return cachedEntity
    end

    cachedNetId, resolveAt = netId, now + RESOLVE_INTERVAL
    cachedEntity = NetworkDoesEntityExistWithNetworkId(netId) and NetworkGetEntityFromNetworkId(netId) or 0
    if cachedEntity == 0 then
        cachedNetId = nil
        return nil
    end
    return cachedEntity
end

---@param entity integer
---@return boolean
local function isClosestToBall(entity)
    local ballCoords = GetEntityCoords(entity)
    local own = #(GetEntityCoords(lib.cache.ped) - ballCoords)

    for _, player in ipairs(GetActivePlayers()) do
        if player ~= lib.cache.playerId and #(GetEntityCoords(GetPlayerPed(player)) - ballCoords) < own + CONTROL_MARGIN then
            return false
        end
    end
    return true
end

---@param entity integer
---@param margin number metres the entity's middle stays inside the walls
---@param bounce number share of the speed into a wall it bounces back with, 0 stops it
---@param vx number?
---@param vy number?
---@param vz number?
function ball.bounceOffWalls(entity, margin, bounce, vx, vy, vz)
    local coords = GetEntityCoords(entity)
    local ox, oy = coords.x - CX, coords.y - CY
    local along, side = ox * FX + oy * FY, ox * RX + oy * RY
    local absSide = math.abs(side)
    local nearSide = absSide > HALF_WIDTH - margin
    local inGoalMouth = absSide < HALF_GOAL and coords.z - CZ < GOAL_HEIGHT
    local pastLine = math.abs(along) > (inGoalMouth and GOAL_BACK or HALF_LENGTH) - margin
    if not nearSide and not pastLine then return end

    if vx == nil then
        local velocity = GetEntityVelocity(entity)
        vx, vy, vz = velocity.x, velocity.y, velocity.z
    end
    ---@cast vx number
    ---@cast vy number
    ---@cast vz number
    local va, vs = vx * FX + vy * FY, vx * RX + vy * RY
    local bounced = false

    if nearSide and vs * side > 0 then
        vs, bounced = -vs * bounce, true
    end
    if pastLine and va * along > 0 then
        va, bounced = -va * bounce, true
    end

    if bounced then
        SetEntityVelocity(entity, FX * va + RX * vs, FY * va + RY * vs, vz)
    end
end

---@param netId integer?
function ball.updateOwnership(netId)
    local entity = getBall(netId)
    if entity == nil then
        controlledBall = nil
        return
    end

    if not NetworkHasControlOfEntity(entity) then
        controlledBall = nil
        local now = GetGameTimer()
        if now < nextClosestCheck then return end
        nextClosestCheck = now + CLOSEST_INTERVAL
        if isClosestToBall(entity) then
            NetworkRequestControlOfEntity(entity)
        end
        return
    end

    if controlledBall ~= entity then
        controlledBall = entity
        FreezeEntityPosition(entity, false)
        SetEntityDynamic(entity, true)
        if FIELD.ballMass then
            SetObjectPhysicsParams(entity, FIELD.ballMass, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0)
        end
        ActivatePhysics(entity)
        local _, size = GetModelDimensions(BALL_HASH)
        ballRadius = size.x
    end

    ball.bounceOffWalls(entity, ballRadius, 1.0)
end

function ball.reset()
    controlledBall = nil
    cachedNetId = nil
end

return ball
