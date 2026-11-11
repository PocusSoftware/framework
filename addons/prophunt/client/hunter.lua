local Config = require('addons.prophunt.config.shared')
local state = require('addons.prophunt.client.state')
local objects = require('addons.prophunt.client.objects')
local util = require('addons.prophunt.client.util')

local PROPHUNT <const> = Config.Prophunt
local SHOT_DISTANCE <const> = 150.0
local SHAPE_TEST_SHOT <const> = 1 | 2 | 8 | 16
local MARKER_ARROW <const> = 2
local OUTSIDE_RGB <const> = { 255, 60, 60 }
local OUTSIDE_CHECK <const> = 500

local frozen = false
---@type integer[] disguise objects of props outside the area, checked every `OUTSIDE_CHECK` ms
local outsideProps = {}
local nextOutsideCheck = 0

local hunter = {}

---@param entity integer
---@return integer? serverId
local function propHit(entity)
    if entity == 0 then return nil end

    local owner = objects.owners[entity]
    if owner then return owner end

    local found = state.found
    for serverId in pairs(state.disguises) do
        if not found[serverId] then
            local player = GetPlayerFromServerId(serverId)
            if player ~= -1 and GetPlayerPed(player) == entity then
                return serverId
            end
        end
    end
    return nil
end

local function markOutsideProps()
    local now = GetGameTimer()
    if now >= nextOutsideCheck then
        nextOutsideCheck = now + OUTSIDE_CHECK
        outsideProps = {}
        for _, object in pairs(objects.byPlayer) do
            if DoesEntityExist(object.entity) and util.isOutside(GetEntityCoords(object.entity)) then
                outsideProps[#outsideProps + 1] = object.entity
            end
        end
    end

    for i = 1, #outsideProps do
        local entity = outsideProps[i]
        if DoesEntityExist(entity) then
            local position = GetEntityCoords(entity)
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(MARKER_ARROW, position.x, position.y, position.z + 2.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 1.0, 1.0, 1.0, OUTSIDE_RGB[1], OUTSIDE_RGB[2], OUTSIDE_RGB[3], 200, true, true, 2, false, nil, nil, false)
        end
    end
end

function hunter.control()
    local hiding = state.hiding
    if hiding and lib.cache.spawned then
        FreezeEntityPosition(lib.cache.ped, true)
        frozen = true
    elseif frozen then
        FreezeEntityPosition(lib.cache.ped, false)
        frozen = false
    end

    if hiding then
        DisablePlayerFiring(lib.cache.playerId, true)
        return
    end

    markOutsideProps()

    if state.round > 0 and IsPedShooting(lib.cache.ped) then
        local _, _, entity = util.castCameraRay(SHOT_DISTANCE, SHAPE_TEST_SHOT)
        local target = propHit(entity)
        if target then
            lib.emitServer(lib.SERVER_EVENT.PROPHUNT_SHOT, { target = target })
        else
            ApplyDamageToPed(lib.cache.ped, PROPHUNT.missDamage, false)
        end
    end
end

---Rechecks which props stand outside on the next frame.
function hunter.refreshOutside()
    nextOutsideCheck = 0
end

function hunter.reset()
    outsideProps = {}
    if frozen then
        FreezeEntityPosition(lib.cache.ped, false)
        frozen = false
    end
end

return hunter
