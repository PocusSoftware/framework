local BUCKET_MIN <const> = 1000
local BUCKET_MAX <const> = 0xFFFFFFFF
local nextBucket = BUCKET_MIN

---@type table<integer, integer>
local occupiedBuckets = setmetatable({}, {
    __index = function()
        return 0
    end,
})

AddEventHandler('onPlayerBucketChange', function(_, bucket, oldBucket)
    if bucket ~= 0 then
        occupiedBuckets[bucket] += 1
    end

    if oldBucket ~= 0 then
        occupiedBuckets[oldBucket] -= 1
    end
end)

---@return integer
local function getAvailableBucket()
    repeat
        nextBucket += 1

        if nextBucket > BUCKET_MAX then
            nextBucket = BUCKET_MIN
        end
    until occupiedBuckets[nextBucket] == nil

    return nextBucket
end

return {
    getAvailable = getAvailableBucket,
}
