local store = require('core.server.gamemodes.games.state')

---@class GamePickup
---@field kind 'medkit'|'armor'|'ammo'|'custom'
---@field coords vector3
---@field model? string
---@field rgb? integer[]
---@field weapon? string|fun(player:integer):string
---@field onCollect? fun(player:integer, ped:integer)

---@class PickupView
---@field id integer
---@field kind string
---@field coords vector3
---@field model? string
---@field rgb? integer[]

---@class PickupEntry
---@field view PickupView
---@field group string
---@field allowed? fun(player:integer, ped:integer):boolean
---@field weapon? string|fun(player:integer):string
---@field reward? fun(player:integer, ped:integer)

---@class PickupState
---@field entries PickupEntry[]
---@field cooldowns table<integer, integer>
---@field running boolean

local serial = 0
local kinds = { medkit = true, armor = true, ammo = true, custom = true }

---@param game Game
---@param state PickupState
local function publish(game, state)
    ---@type PickupView[]
    local list = {}
    for i, entry in ipairs(state.entries) do list[i] = entry.view end
    game.data.__pickups = #list > 0 and list or nil
    store.syncState(game)
end

---@param game Game
---@param src integer
---@return integer?
local function playerPed(game, src)
    local key = tostring(src)
    if store.playerToGame[src] ~= game or GetPlayerRoutingBucket(key) ~= game.bucket then return end
    local ped = GetPlayerPed(key)
    if ped ~= 0 and DoesEntityExist(ped) and NetworkGetEntityOwner(ped) == src
    and GetEntityRoutingBucket(ped) == game.bucket and GetEntityHealth(ped) > 0 then return ped end
end

local function callable(value)
    if type(value) == 'function' then return true end
    local mt = getmetatable(value)
    return type(mt) == 'table' and mt.__call ~= nil
end

---@param fn function
---@return any
local function invoke(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
    print(('Pickup callback failed: %s'):format(result))
end

---@param game Game
---@param state PickupState
---@param src integer
---@param ped integer
---@param now integer
---@return boolean
local function collect(game, state, src, ped, now)
    local pos = GetEntityCoords(ped)
    for i, entry in ipairs(state.entries) do
        local item = entry.view
        if #(pos - item.coords) <= 1.8
        and (item.kind ~= 'medkit' or GetEntityHealth(ped) < GetEntityMaxHealth(ped))
        and (item.kind ~= 'armor' or GetPedArmour(ped) < 100)
        and (not entry.allowed or invoke(entry.allowed, src, ped) == true) then
            local weapon = entry.weapon
            if weapon and type(weapon) ~= 'string' then weapon = invoke(weapon, src) end
            if item.kind == 'ammo' and (type(weapon) ~= 'string' or weapon == '') then return false end
            if state.entries[i] ~= entry or game.state ~= 'running' or store.games[game.id] ~= game
            or playerPed(game, src) ~= ped or #(GetEntityCoords(ped) - item.coords) > 1.8 then return false end
            table.remove(state.entries, i)
            state.cooldowns[src] = now + 1000
            if item.kind == 'armor' then SetPedArmour(ped, 100) end
            lib.emitClient(src, lib.CLIENT_EVENT.PICKUP_COLLECTED, {
                id = item.id, kind = item.kind, weapon = weapon,
            })
            if entry.reward then invoke(entry.reward, src, ped) end
            return true
        end
    end
    return false
end

---@param game Game
---@param state PickupState
local function start(game, state)
    if state.running or #state.entries == 0 then return end
    state.running = true
    lib.tick.add(function(now)
        if store.games[game.id] ~= game or game.state ~= 'running' or #state.entries == 0 then
            state.running = false
            return false
        end
        local changed = false
        for _, src in ipairs(game.players) do
            if #state.entries == 0 or game.state ~= 'running' then break end
            if now >= (state.cooldowns[src] or 0) then
                local ped = playerPed(game, src)
                if ped and collect(game, state, src, ped, now) then changed = true end
            end
        end
        if changed and store.games[game.id] == game and game.state == 'running' then publish(game, state) end
    end, 250, nil, 250)
end

---@param id integer
---@param group string
---@param items GamePickup[]
---@param allowed? fun(player:integer, ped:integer):boolean
---@return boolean
local function setPickups(id, group, items, allowed)
    local game = store.games[id]
    if not game or game.state ~= 'running' or type(group) ~= 'string' or group == '' or type(items) ~= 'table' then return false end
    if allowed ~= nil and not callable(allowed) then return false end
    ---@type PickupState
    local state = game.pickupState or { entries = {}, cooldowns = {}, running = false }
    ---@type PickupEntry[]
    local entries = {}
    for _, entry in ipairs(state.entries) do
        if entry.group ~= group then entries[#entries + 1] = entry end
    end
    if #entries + #items > 32 then return false end
    for i in pairs(items) do
        if math.type(i) ~= 'integer' or i < 1 or i > #items then return false end
    end
    for i = 1, #items do
        local item = items[i]
        if type(item) ~= 'table' or not kinds[item.kind] or not lib.validate(item.coords, 'vector3') then return false end
        if item.kind == 'custom' and (not item.model or not item.onCollect) then return false end
        if item.onCollect ~= nil and not callable(item.onCollect) then return false end
        if item.kind == 'ammo' and not (type(item.weapon) == 'string' and item.weapon ~= '' or callable(item.weapon)) then return false end
        if item.model ~= nil and (type(item.model) ~= 'string' or item.model == '') then return false end
        local rgb = item.rgb
        if rgb ~= nil then
            if type(rgb) ~= 'table' or #rgb ~= 3 then return false end
            for i = 1, 3 do
                if math.type(rgb[i]) ~= 'integer' or rgb[i] < 0 or rgb[i] > 255 then return false end
            end
            rgb = { rgb[1], rgb[2], rgb[3] }
        end
        serial = serial + 1
        entries[#entries + 1] = {
            group = group, allowed = allowed, reward = item.onCollect,
            weapon = item.kind == 'ammo' and item.weapon or nil,
            view = { id = serial, kind = item.kind, coords = item.coords, model = item.model, rgb = rgb },
        }
    end
    state.entries = entries
    game.pickupState = state
    publish(game, state)
    start(game, state)
    return true
end

return setPickups
