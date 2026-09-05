local CreateThread = CreateThread
local GetEntityCoords = GetEntityCoords
local Wait = Wait
local pairs = pairs
local type = type
local sqrt = math.sqrt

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
local nearbyList = {}
local nearbyCount = 0

local function startNearby()
    if nearbyRunning then return end
    nearbyRunning = true

    CreateThread(function()
        while nearbyCount > 0 do
            for i = 1, nearbyCount do
                local point = nearbyList[i]
                if point?.nearby then
                    point:nearby()
                end
            end
            Wait(0)
        end
        nearbyRunning = false
    end)
end

local function removePoint(self)
    if closestPoint?.id == self.id then
        closestPoint = nil
    end
    points[self.id] = nil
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

CreateThread(function()
    while true do
        if next(points) then
            local ped = lib.cache.ped
            if ped and ped ~= 0 then
                local coords = GetEntityCoords(ped)
                local px, py, pz = coords.x, coords.y, coords.z

                closestPoint = nil
                local nextCount = 0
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
                        nextCount += 1
                        nearbyList[nextCount] = point

                        if not newClosest or dist < newClosest.currentDistance then
                            if newClosest then newClosest.isClosest = nil end
                            point.isClosest = true
                            newClosest = point
                        end

                        if not point.inside then
                            point.inside = true
                            if point.onEnter then point:onEnter() end
                        end
                    elseif point.inside then
                        if point.onExit then point:onExit() end
                        point.inside = nil
                        point.currentDistance = nil
                    end
                end

                for i = nextCount + 1, nearbyCount do
                    nearbyList[i] = nil
                end
                nearbyCount = nextCount
                closestPoint = newClosest

                if nearbyCount > 0 then
                    startNearby()
                end
            end
        elseif nearbyCount > 0 then
            for i = 1, nearbyCount do
                nearbyList[i] = nil
            end
            nearbyCount = 0
            closestPoint = nil
        end

        Wait(300)
    end
end)

lib.points = {}

---@overload fun(data: PointProperties): CPoint
---@overload fun(coords: vector3, distance: number, data?: PointProperties): CPoint
---@return CPoint
function lib.points.new(...)
    local args = { ... }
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
    return self
end

---@return table<number, CPoint>
function lib.points.getAllPoints() return points end

---@return CPoint?
function lib.points.getClosestPoint() return closestPoint end
