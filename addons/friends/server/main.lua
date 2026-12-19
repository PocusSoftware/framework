local db = core.db
---@class FriendRow
---@field id integer
---@field name? string
---@field status string

---@type table<integer, table<integer, boolean>>, table<string, {from: integer, expires: integer}>
local friends, requests = {}, {}
local REQUEST_MS <const> = 120000

---@param a integer
---@param b integer
local function link(a, b)
    friends[a] = friends[a] or {}
    friends[b] = friends[b] or {}
    friends[a][b] = true
    friends[b][a] = true
end

---@param a integer
---@param b integer
local function key(a, b)
    return ('friend:%d:%d'):format(math.min(a, b), math.max(a, b))
end

AddEventHandler('onResourceStart', function(resource)
    if resource ~= lib.resourceName then return end
    db.iterateKvp('friend:', function(_, pair)
        link(pair[1], pair[2])
    end)
end)

local function notify(pid, message, other)
    local src = db.getSourceFromPermanentId(pid)
    if src then
        lib.notify(src, { title = lib.locale('friends.title'), description = lib.locale('friends.' .. message, other), type = 'info' })
    end
end

local function pending(from, to)
    local request = requests[key(from, to)]
    return request and request.from == from and request.expires > GetGameTimer()
end

local function add(pid, target)
    if pid == target or not lib.resolvePlayerId(target) then return notify(pid, 'invalid') end
    if friends[pid] and friends[pid][target] then return notify(pid, 'already', target) end
    if pending(target, pid) then return notify(pid, 'received', target) end
    if pending(pid, target) then return notify(pid, 'pending', target) end

    local id = key(pid, target)
    local request = { from = pid, expires = GetGameTimer() + REQUEST_MS }
    requests[id] = request
    SetTimeout(REQUEST_MS, function()
        if requests[id] == request then requests[id] = nil end
    end)
    notify(pid, 'sent', target)
    notify(target, 'received', pid)
end

local function respond(pid, target, accept)
    if not pending(target, pid) then return notify(pid, 'missing') end
    local id = key(pid, target)
    requests[id] = nil
    if not accept then return notify(pid, 'declined', target) end
    link(pid, target)
    SetResourceKvpNoSync(id, json.encode({ pid, target }))
    db.scheduleFlush()
    notify(pid, 'added', target)
    notify(target, 'added', pid)
end

local function remove(pid, target)
    if not friends[pid] or not friends[pid][target] then return notify(pid, 'missing') end
    friends[pid][target], friends[target][pid] = nil, nil
    DeleteResourceKvpNoSync(key(pid, target))
    db.scheduleFlush()
    notify(pid, 'removed', target)
end

local actions = {
    add = add,
    accept = function(pid, target) respond(pid, target, true) end,
    decline = function(pid, target) respond(pid, target, false) end,
    remove = remove,
}
for name, action in pairs(actions) do
    lib.addCommand('friend' .. name, {
        help = lib.locale('friends.' .. name),
        params = { { name = 'id', type = 'number', help = lib.locale('friends.id') } },
    }, function(source, args)
        local pid = db.getPermanentId(source)
        if not pid then return end
        local target = math.tointeger(args.id)
        if not target or target < 1 then return notify(pid, 'invalid') end
        action(pid, target)
    end)
end

lib.callback.register(lib.CALLBACK.GET_FRIENDS, function(source)
    local pid = db.getPermanentId(source)
    if not pid then return nil end
    ---@type FriendRow[]
    local rows = {}
    ---@param id integer
    ---@param status string
    local function append(id, status)
        local src = lib.resolvePlayerId(id)
        rows[#rows + 1] = { id = id, name = src and GetPlayerName(src) or nil, status = status }
    end
    for id in pairs(friends[pid] or {}) do
        append(id, 'friend')
    end
    for _, src in ipairs(GetPlayers()) do
        local id = db.getPermanentId(src)
        if id and id ~= pid and not (friends[pid] and friends[pid][id]) then
            append(id, pending(id, pid) and 'incoming' or pending(pid, id) and 'pending' or 'available')
        end
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return rows
end)
