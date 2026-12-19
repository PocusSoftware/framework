local ROW_HEIGHT <const> = 0.034
local HEADER_HEIGHT <const> = 0.041
local PORTRAIT_HEIGHT <const> = 0.030

---@class ScoreboardPortrait
---@field ped integer
---@field handle integer
---@field texture? string

---@type table<integer, ScoreboardPortrait>
local portraits = {}
---@type ScoreboardData?
local current
local countText, pageText, countdownText = '', '', ''
---@type string?
local lastCountdown
local nextPortraitCheck = 0
local left, top, width, portraitWidth = 0.0, 0.0, 0.0, 0.0
---@type {name:string, level:string, r:integer, g:integer, b:integer}[]
local lines = {}

local function release()
    for id, portrait in pairs(portraits) do
        UnregisterPedheadshot(portrait.handle)
        portraits[id] = nil
    end
    current = nil
    lines = {}
end

---@param name string
---@return string
local function displayName(name)
    local clean = name:gsub('[%c~]', ' ')
    local cut = utf8.offset(clean, 21)
    return cut and cut <= #clean and clean:sub(1, cut - 1) .. '…' or clean
end

---@param data ScoreboardData
local function prepare(data)
    local aspect = GetAspectRatio(false)
    local inset = (1.0 - GetSafeZoneSize()) * 0.5
    left, top = inset + 0.012, inset + 0.075
    width, portraitWidth = 0.51 / aspect, PORTRAIT_HEIGHT / aspect
    countText = lib.locale('ui.players', data.total)
    pageText = data.pages > 1 and lib.locale('ui.score_page', data.page, data.pages) or ''
    ---@type table<integer, integer>
    local peds = {}
    lines = {}
    for i = 1, #data.rows do
        local row = data.rows[i]
        local player = GetPlayerFromServerId(row.serverId)
        if player ~= -1 then
            local ped = GetPlayerPed(player)
            if ped ~= 0 then peds[row.serverId] = ped end
        end
        local r, g, b = GetHudColour(row.colour)
        lines[i] = {
            name = displayName(row.name),
            level = row.level and tostring(row.level) or '',
            r = r, g = g, b = b,
        }
    end
    for id, portrait in pairs(portraits) do
        if peds[id] ~= portrait.ped then
            UnregisterPedheadshot(portrait.handle)
            portraits[id] = nil
        end
    end
    for id, ped in pairs(peds) do
        if not portraits[id] then
            local handle = RegisterPedheadshot(ped)
            if handle >= 0 then portraits[id] = { ped = ped, handle = handle } end
        end
    end
    nextPortraitCheck = 0
    current = data
end

---@param value string
---@param x number
---@param y number
---@param right? boolean
local function text(value, x, y, right)
    SetTextFont(0)
    SetTextScale(0.30, 0.30)
    SetTextColour(255, 255, 255, 255)
    SetTextRightJustify(right == true)
    SetTextWrap(0.0, right and x or 1.0)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(value)
    EndTextCommandDisplayText(x, y - 0.012)
end

---@param data ScoreboardData?
---@param countdown string?
local function draw(data, countdown)
    if not data then
        release()
        return
    end
    if data ~= current then prepare(data) end
    if countdown ~= lastCountdown then
        lastCountdown = countdown
        countdownText = countdown and lib.locale('ui.starting_in', countdown) or ''
    end

    local now = GetGameTimer()
    if now >= nextPortraitCheck then
        nextPortraitCheck = now + 200
        for _, portrait in pairs(portraits) do
            local handle = portrait.handle
            if not portrait.texture and IsPedheadshotReady(handle) and IsPedheadshotValid(handle) then
                portrait.texture = GetPedheadshotTxdString(handle)
            end
        end
    end

    local center = left + width * 0.5
    local right = left + width - 0.006
    DrawRect(center, top, width, HEADER_HEIGHT, 23, 45, 70, 235)
    text(data.title, left + 0.006, top)
    text(countdown and countdownText or countText, right, top, true)

    ---@type number
    local y = top + (HEADER_HEIGHT - ROW_HEIGHT) * 0.5
    for i = 1, #data.rows do
        local row, line = data.rows[i], lines[i]
        y = y + ROW_HEIGHT
        if row.serverId == lib.cache.serverId then
            DrawRect(center, y, width, ROW_HEIGHT, 43, 82, 110, 230)
        else
            DrawRect(center, y, width, ROW_HEIGHT, 12, 16, 22, i % 2 == 0 and 192 or 212)
        end
        DrawRect(left + 0.0015, y, 0.003, ROW_HEIGHT, line.r, line.g, line.b, 255)
        local portrait = portraits[row.serverId]
        if portrait and portrait.texture then
            DrawSprite(portrait.texture, portrait.texture, left + 0.005 + portraitWidth * 0.5, y,
                portraitWidth, PORTRAIT_HEIGHT, 0.0, 255, 255, 255, 255)
        end
        local rank = left + portraitWidth + width * 0.10
        text(line.level, rank, y, true)
        text(line.name, rank + 0.006, y)
        text(row.text, right, y, true)
    end
    if data.pages > 1 then
        ---@type number
        local footerY = y + ROW_HEIGHT
        DrawRect(center, footerY, width, ROW_HEIGHT, 23, 45, 70, 235)
        text(countText, left + 0.006, footerY)
        text(pageText, right, footerY, true)
    end
end

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then release() end
end)

return draw
