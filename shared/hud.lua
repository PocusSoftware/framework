--- GTA's HUD colour ids and the time format of its timers, shared so game modes can pick team
--- colours and texts without depending on a UI pack.

--- HUD colour ids, as the scaleforms and `SET_COLOUR` take them.
local HUD_COLOURS <const> = {
    white = 1,
    grey = 3,
    red = 6,
    blue = 9,
    yellow = 12,
    orange = 15,
    green = 18,
    purple = 21,
    pink = 24,
    freemode = 116,
}

--- Close RGB values of those HUD colours, for text drawn in them.
---@type table<integer, integer[]>
local HUD_RGB <const> = {
    [1] = { 240, 240, 240 },
    [3] = { 155, 155, 155 },
    [6] = { 224, 50, 50 },
    [9] = { 93, 182, 229 },
    [12] = { 240, 200, 80 },
    [15] = { 234, 142, 25 },
    [18] = { 114, 204, 114 },
    [21] = { 132, 102, 226 },
    [24] = { 203, 54, 148 },
    [116] = { 45, 110, 185 },
}

local MAX_CACHED_SECONDS <const> = 3600

---@type table<integer, string> seconds -> "mm:ss", timer bars redraw the same text every frame
local timeTexts = {}

--- "mm:ss" of the whole seconds left in `ms`, rounded up like GTA Online's timers.
---@param ms number
---@return string
local function formatTime(ms)
    local seconds = math.max(math.ceil(ms / 1000), 0)
    local text = timeTexts[seconds]
    if text == nil then
        text = ('%02d:%02d'):format(seconds // 60, seconds % 60)
        if seconds <= MAX_CACHED_SECONDS then
            timeTexts[seconds] = text
        end
    end
    return text
end

return {
    HUD_COLOURS = HUD_COLOURS,
    HUD_RGB = HUD_RGB,
    formatTime = formatTime,
}
