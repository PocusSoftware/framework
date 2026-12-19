---@type table<integer, boolean>
local consumed = {}
local LIFT <const> = 1.0
local styles = {
    medkit = { model = 'prop_ld_health_pack', rgb = { 75, 235, 145 } },
    armor = { model = 'prop_bodyarmour_03', rgb = { 95, 145, 255 } },
    ammo = { model = 'prop_box_ammo03a', rgb = { 255, 195, 72 } },
}

---@class PickupProp
---@field kind string
---@field rgb integer[]
---@field model integer
---@field coords vector3
---@field handle? integer
---@field glowZ? number
---@field deadline? integer

---@type table<integer, PickupProp>
local props = {}

---@param slot integer
local function removeProp(slot)
    local prop = props[slot]
    if not prop then return end
    props[slot] = nil
    if prop.deadline then SetModelAsNoLongerNeeded(prop.model) end
    if prop.handle and DoesEntityExist(prop.handle) and GetEntityModel(prop.handle) == prop.model then
        DeleteEntity(prop.handle)
    end
end

local function clearProps()
    for slot in pairs(props) do removeProp(slot) end
end

AddEventHandler('onClientResourceStop', function(name)
    if name == lib.resourceName then clearProps() end
end)

---@param item PickupView
local function addProp(item)
    local style = styles[item.kind]
    if not style and not item.model then return end
    local model = math.floor(joaat(item.model or style.model))
    local prop = { model = model, coords = item.coords, kind = item.kind, rgb = item.rgb or (style and style.rgb) or { 116, 154, 250 } }
    props[item.id] = prop
    if IsModelInCdimage(model) and IsModelValid(model) then
        RequestModel(model)
        prop.deadline = GetGameTimer() + 5000
    end
end

---@param prop PickupProp
local function place(prop)
    local pos = prop.coords
    local timeout = GetGameTimer() >= prop.deadline
    if HasModelLoaded(prop.model) then
        local found, z = GetGroundZFor_3dCoord(pos.x, pos.y, pos.z + 3.0, false)
        if not found or math.abs(z - pos.z) >= 3.0 then
            if not timeout then return end
            z = pos.z - 1.0
        end
        local min, max = GetModelDimensions(prop.model)
        local base = z + LIFT + 0.02
        prop.glowZ = base + (max.z - min.z) * 0.5
        local obj = CreateObjectNoOffset(prop.model, pos.x, pos.y, base - min.z, false, true, false)
        if obj ~= 0 then
            prop.handle = obj
            FreezeEntityPosition(obj, true)
            SetEntityCollision(obj, false, false)
            SetEntityCompletelyDisableCollision(obj, false, false)
        end
    end
    if prop.handle or timeout then
        SetModelAsNoLongerNeeded(prop.model)
        prop.deadline = nil
    end
end

local glowEnabled = true

---@param prop PickupProp
---@param rgb integer[]
local function glow(prop, rgb)
    local pos = prop.coords
    local ok, err = pcall(DrawGlowSphere, pos.x, pos.y, prop.glowZ or pos.z, 0.55,
        rgb[1], rgb[2], rgb[3], 0.45, false, true)
    if not ok then
        glowEnabled = false
        print(('Pickup glow disabled (%s)'):format(err))
    end
end

local draw = lib.activeLoop(function() return next(props) ~= nil end, function()
    local ped = lib.cache.ped
    local here = GetEntityCoords(ped)
    local visible, loading = false, false
    for _, prop in pairs(props) do
        if prop.deadline then
            place(prop)
            loading = true
        end
        local distance = #(here - prop.coords)
        if distance <= 5.0 and prop.handle and DoesEntityExist(prop.handle) and GetEntityModel(prop.handle) == prop.model then
            SetEntityNoCollisionEntity(prop.handle, ped, true)
            visible = true
        end
        if glowEnabled and distance <= 35.0 then
            visible = true
            glow(prop, prop.rgb)
        end
    end
    if not visible then return loading and 50 or 250 end
end)

---@param game? ClientPayload.GameState
local function sync(game)
    ---@type PickupView[]?
    local items = game and game.state == 'running' and game.data and game.data.__pickups or nil
    if not items then
        clearProps()
        if next(consumed) then consumed = {} end
        return
    end
    ---@type table<integer, boolean>
    local present = {}
    for _, item in ipairs(items) do
        present[item.id] = true
        if not consumed[item.id] and lib.cache.spawned ~= false and not props[item.id] then addProp(item) end
    end
    for id in pairs(consumed) do
        if not present[id] then consumed[id] = nil end
    end
    for id in pairs(props) do
        if not present[id] or lib.cache.spawned == false then removeProp(id) end
    end
    draw()
end

lib.onCache('game', sync)
lib.onCache('spawned', function() sync(lib.cache.game) end)

lib.onClient(lib.CLIENT_EVENT.PICKUP_COLLECTED, function(item)
    if source ~= 65535 or type(item) ~= 'table' then return end
    local game = lib.cache.game
    local prop = props[item.id]
    if not game or game.state ~= 'running' or not prop or prop.kind ~= item.kind then return end
    if item.kind == 'ammo' and type(item.weapon) ~= 'string' then return end
    consumed[item.id] = true
    removeProp(item.id)
    local ped = lib.cache.ped
    if not ped or IsEntityDead(ped) then return end
    if item.kind == 'medkit' then
        SetEntityHealth(ped, GetEntityMaxHealth(ped))
    elseif item.kind == 'ammo' then
        AddAmmoToPed(ped, math.floor(joaat(item.weapon)), 90)
    end
    lib.ui.sound('pickup')
    if item.kind ~= 'custom' then lib.ui.feed(lib.locale('pickups.' .. item.kind)) end
end)
