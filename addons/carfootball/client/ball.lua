local config = require('addons.carfootball.config.shared')
local field = require('addons.carfootball.shared.field')
local state = require('addons.carfootball.client.state')

local FIELD <const> = config.CarFootball
local BALL_HASH <const> = math.floor(joaat(FIELD.ball))
local HALF_LENGTH <const> = field.HALF_LENGTH
local HALF_WIDTH <const> = FIELD.fieldWidth / 2
local HALF_GOAL <const> = field.HALF_GOAL
local GOAL_BACK <const> = HALF_LENGTH + FIELD.goalDepth
local CONTROL_MARGIN <const> = 3.0 ---@type number metres closer than everyone else before taking the ball over
local CLOSEST_INTERVAL <const> = 250 ---@type integer ms between `isClosestToBall` checks

---@type integer? the ball entity this client last set up after taking it over
local controlledBall
---@type number metres from the ball's middle to its surface
local ballRadius = 0.0
---@type number game timer of the next `isClosestToBall` check
local nextClosestCheck = 0

local ball = {
    HASH = BALL_HASH,
}

---@return integer? ball entity, nil while it is not in play or not in scope yet
local function getBall()
    local netId = state.ballNetId
    if netId == nil or not NetworkDoesEntityExistWithNetworkId(netId) then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)
    return entity ~= 0 and entity or nil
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
function ball.bounceOffWalls(entity, margin, bounce)
    local along, side, height = field.toField(GetEntityCoords(entity))
    local velocity = GetEntityVelocity(entity)
    local forward, right = field.FORWARD, field.RIGHT
    local va, vs = dot(velocity.xy, forward), dot(velocity.xy, right)
    local bounced = false

    if math.abs(side) > HALF_WIDTH - margin and vs * side > 0 then
        vs, bounced = -vs * bounce, true
    end

    local inGoalMouth = math.abs(side) < HALF_GOAL and height < FIELD.goalHeight
    local pastLine = math.abs(along) > (inGoalMouth and GOAL_BACK or HALF_LENGTH) - margin
    if pastLine and va * along > 0 then
        va, bounced = -va * bounce, true
    end

    if bounced then
        local flat = forward * va + right * vs
        SetEntityVelocity(entity, flat.x, flat.y, velocity.z)
    end
end

function ball.updateOwnership()
    local entity = getBall()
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
end

return ball
