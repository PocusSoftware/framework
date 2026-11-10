local PLAYER_BUCKET_OFFSET <const> = 10
local MAX_SERVER_ID <const> = 0xFFFF
local BUCKET_MIN <const> = MAX_SERVER_ID + PLAYER_BUCKET_OFFSET
local BUCKET_MAX <const> = 0xFFFFFFFF
local nextBucket = BUCKET_MIN

---@return integer
local function getAvailableBucket()
    nextBucket += 1

    if nextBucket > BUCKET_MAX then
        nextBucket = BUCKET_MIN
    end

    return nextBucket
end

---@param player integer
---@return integer
local function forPlayer(player)
    return player + PLAYER_BUCKET_OFFSET
end

return {
    getAvailable = getAvailableBucket,
    forPlayer = forPlayer,
}
