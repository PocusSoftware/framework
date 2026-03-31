local dbEvents = elib.require('server.events')

---@param source number
---@return number
local function getPlayerXP(source)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    if not raw then return 0 end
    local data = json.decode(raw)
    return data and data.xp or 0
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}

    local multiplier = dbEvents.getXPMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    data.xp = (data.xp or 0) + adjustedAmount

    SetResourceKvp('stats:' .. license, json.encode(data))
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}
    local current = data.xp or 0

    if current < amount then return false end

    data.xp = current - amount
    SetResourceKvp('stats:' .. license, json.encode(data))
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}

    data.xp = amount
    SetResourceKvp('stats:' .. license, json.encode(data))
    return true
end

return {
    GetPlayerXP = getPlayerXP,
    AddPlayerXP = addPlayerXP,
    RemovePlayerXP = removePlayerXP,
    SetPlayerXP = setPlayerXP,
}
