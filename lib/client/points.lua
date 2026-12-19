local GetEntityCoords = GetEntityCoords
local pairs = pairs
local type = type
local sqrt = math.sqrt
local xpcall = xpcall
local traceback = debug.traceback
local trace = Citizen.Trace

local lib = _G.lib

---@class PointProperties
---@field coords vector3
---@field distance number radius (meters) within which onEnter/nearby/onExit fire
---@field onEnter? fun(self: CPoint)
---@field onExit? fun(self: CPoint)
---@field nearby? fun(self: CPoint)
---@field [string] any

---@class CPoint : PointProperties
---@field id number
---@field radius number
---@field radius2 number squared radius, precomputed
---@field currentDistance? number last measured distance (set when inside)
---@field inside? boolean
---@field isClosest? boolean
---@field remove fun()

---@type table<number, CPoint>
local points = {}
local pointId = 0

---@type CPoint?
local closestPoint

local nearbyRunning = false
---@type CPoint[]
local nearbyList = {}
local nearbyCount = 0

local function runNearby()
    if nearbyCount == 0 then return false end

    for i = 1, nearbyCount do
        local point = nearbyList[i]
        if point and points[point.id] == point and point.nearby then
            point:nearby()
        end
    end
end

local function stopNearby()
    nearbyRunning = false
end

local function startNearby()
    if nearbyRunning then return end
    nearbyRunning = true
    lib.tick.add(runNearby, 0, stopNearby)
end

---@param self CPoint
local function removePoint(self)
    if closestPoint?.id == self.id then
        closestPoint = nil
    end
    points[self.id] = nil
    self.inside, self.isClosest, self.currentDistance = nil, nil, nil
end

local function toVector(coords)
    local t = type(coords)
    if t == 'vector3' then
        return coords
    elseif t == 'vector4' or t == 'table' then
        return vector3(coords[1] or coords.x, coords[2] or coords.y, coords[3] or coords.z)
    end
    error(('expected vector3, vector4 or table (received %s)'):format(t), 2)
end

---@param fn fun(self: CPoint)
---@param point CPoint
local function callPoint(fn, point)
    local ok, err = xpcall(fn, traceback, point)
    if not ok then
        trace(('^1SCRIPT ERROR: %s^7\n'):format(err))
    end
end

local scanRunning = false

local function scanPoints()
    if next(points) then
        local ped = lib.cache.ped
        if ped and ped ~= 0 then
            local coords = GetEntityCoords(ped)
            local px, py, pz = coords.x, coords.y, coords.z

            if closestPoint then closestPoint.isClosest = nil end
            closestPoint = nil
            local nextCount = 0
            ---@type CPoint?
            local newClosest

            for _, point in pairs(points) do
                local pc = point.coords
                local dx = px - pc.x
                local dy = py - pc.y
                local dz = pz - pc.z
                local dist2 = dx * dx + dy * dy + dz * dz

                if dist2 <= point.radius2 then
                    local dist = sqrt(dist2)
                    point.currentDistance = dist
                    if not point.inside then
                        point.inside = true
                        if point.onEnter then callPoint(point.onEnter, point) end
                    end

                    if points[point.id] == point then
                        nextCount += 1
                        nearbyList[nextCount] = point

                        if not newClosest or not newClosest.currentDistance or dist < newClosest.currentDistance then
                            if newClosest then newClosest.isClosest = nil end
                            point.isClosest = true
                            newClosest = point
                        end
                    end
                elseif point.inside then
                    if point.onExit then callPoint(point.onExit, point) end
                    point.inside = nil
                    point.currentDistance = nil
                end
            end

            for i = nextCount + 1, nearbyCount do
                nearbyList[i] = nil
            end
            nearbyCount = nextCount
            if newClosest and points[newClosest.id] then closestPoint = newClosest end

            if nearbyCount > 0 then
                startNearby()
            end
        end
        return
    end

    for i = 1, nearbyCount do
        nearbyList[i] = nil
    end
    nearbyCount = 0
    closestPoint = nil
    return false
end

local function scanStopped()
    scanRunning = false
end

---@class PocusPoints
lib.points = {}

---@overload fun(data: PointProperties): CPoint
---@overload fun(coords: vector3, distance: number, data?: PointProperties): CPoint
---@return CPoint
function lib.points.new(...)
    ---@type any[]
    local args = { ... }
    ---@type PointProperties
    local self

    if type(args[1]) == 'table' then
        self = args[1]
    else
        self = {
            coords = args[1],
            distance = args[2],
        }
        if args[3] then
            table.clone(args[3], self)
        end
    end

    self.id = pointId + 1
    pointId = self.id
    self.coords = toVector(self.coords)
    self.distance = self.distance or 2.0
    self.radius = self.distance
    self.radius2 = self.distance * self.distance
    self.remove = removePoint

    points[self.id] = self
    if not scanRunning then
        scanRunning = true
        lib.tick.add(scanPoints, 250, scanStopped)
    end
    return self
end

---@return table<number, CPoint>
function lib.points.getAllPoints() return points end

---@return CPoint?
function lib.points.getClosestPoint() return closestPoint end
