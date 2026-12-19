local db = core.db

local SetResourceKvpNoSync = SetResourceKvpNoSync
local DeleteResourceKvpNoSync = DeleteResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local json = json

---@class Crew
---@field id integer
---@field name string
---@field owner integer permanent id
---@field members integer[] permanent ids, index 1 is the founder
---@field public boolean

---@type table<integer, Crew>
local crews = {}
---@type table<integer, integer>
local crewOfPid = {}
---@type table<integer, { id: integer }>
local pendingInvites = {}

---@type integer
local nextCrewId = 0

---@return integer id for a new crew
local function nextId()
    nextCrewId = nextCrewId + 1
    return nextCrewId
end

---@param crew Crew
local function saveCrew(crew)
    SetResourceKvpNoSync('crew:' .. crew.id, json.encode(crew))
    FlushResourceKvp()
end

---@param crew Crew
local function deleteCrew(crew)
    crews[crew.id] = nil
    lib.hook.emit('crew:deleted', crew.id)
    DeleteResourceKvpNoSync('crew:' .. crew.id)
    FlushResourceKvp()
end

local function loadCrews()
    db.iterateKvp('crew:', function(_, crew)
        ---@cast crew Crew
        crews[crew.id] = crew

        for i = 1, #crew.members do
            crewOfPid[crew.members[i]] = crew.id
        end

        if crew.id > nextCrewId then
            nextCrewId = crew.id
        end
    end)
end

---@param name string
---@return integer?
local function findCrewByName(name)
    for id, crew in pairs(crews) do
        if crew.name:lower() == name:lower() then
            return id
        end
    end
end

---@param name string?
---@return boolean
local function isValidName(name)
    return type(name) == 'string' and #name >= 3 and #name <= 20 and name:match('^%w+$') ~= nil
end

---@param crew Crew?
---@return { name: string, public: boolean, members: integer[] }?
local function toClientCrew(crew)
    if not crew then return nil end
    return { name = crew.name, public = crew.public, members = crew.members }
end

---@param targetPid integer
---@param crew Crew?
local function pushCrewToPid(targetPid, crew)
    local src = db.getSourceFromPermanentId(targetPid)
    if src then
        lib.emitClient(src, lib.CLIENT_EVENT.CREW_UPDATED, { crew = toClientCrew(crew) })
    end
end

---@param crew Crew
local function pushCrewToMembers(crew)
    for i = 1, #crew.members do
        pushCrewToPid(crew.members[i], crew)
    end
end

---@param crew Crew
---@param count integer
---@return integer[]
local function onlineSources(crew, count)
    ---@type integer[]
    local sources = {}
    local size = 0

    for i = 1, #crew.members do
        if size >= count then
            break
        end

        local src = db.getSourceFromPermanentId(crew.members[i])
        if src then
            size = size + 1
            sources[size] = src
        end
    end

    return sources
end

return {
    crews = crews,
    crewOfPid = crewOfPid,
    pendingInvites = pendingInvites,
    nextId = nextId,
    saveCrew = saveCrew,
    deleteCrew = deleteCrew,
    loadCrews = loadCrews,
    findCrewByName = findCrewByName,
    isValidName = isValidName,
    pushCrewToPid = pushCrewToPid,
    pushCrewToMembers = pushCrewToMembers,
    onlineSources = onlineSources,
}
