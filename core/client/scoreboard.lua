local REFRESH_MS <const> = 1500
local REQUEST_TIMEOUT <const> = 5000
local INPUT_FRONTEND_UP <const> = 172
local INPUT_FRONTEND_DOWN <const> = 173

---@type ScoreboardData?
local board
---@type TickTask?
local task
---@type number?
local lobbyEndsAt
local held = false
local requestId = 0
local refreshAt = 0
---@type string?
local mode

local function reset()
    requestId += 1
    refreshAt = 0
    if board then lib.ui.scoreboard(nil) end
    board = nil
end

---@param now number
---@param page integer?
local function request(now, page)
    requestId += 1
    local id = requestId
    refreshAt = now + REQUEST_TIMEOUT
    lib.callback.pcall(lib.CALLBACK.GET_SCOREBOARD, function(ok, data)
        ---@cast data ScoreboardData?
        if id ~= requestId then return end
        refreshAt = GetGameTimer() + REFRESH_MS
        if ok and type(data) == 'table' then
            board = data
        end
    end, page)
end

---@param now number
---@return integer|false|nil
local function draw(now)
    if not held and not lobbyEndsAt then return false end
    if not lib.ui.hasScoreboard() then return 500 end

    local page = board and board.page
    if held and board and board.pages > 1 and not lib.isInputBlocked() then
        if IsControlJustPressed(0, INPUT_FRONTEND_UP) then
            request(now, (board.page - 2) % board.pages + 1)
        elseif IsControlJustPressed(0, INPUT_FRONTEND_DOWN) then
            request(now, board.page % board.pages + 1)
        end
    end
    if now >= refreshAt then request(now, page) end
    if board then
        lib.ui.scoreboard(board, lobbyEndsAt and core.hud.formatTime(lobbyEndsAt - now) or nil)
    end
end

local function update()
    if not held and not lobbyEndsAt then
        if task then task:stop() end
        task = nil
        reset()
    elseif not task or task.stopped then
        task = lib.tick.add(draw)
    end
end

lib.onCache('game', function(game)
    ---@type string?
    local nextMode = game and game.mode
    if mode == nextMode then return end
    mode = nextMode
    lobbyEndsAt = nil
    reset()
    update()
end)

lib.onClient(lib.CLIENT_EVENT.GAME_LOBBY, function(payload)
    lobbyEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    reset()
    update()
end)

lib.addKeybind({
    name = 'hud_info',
    description = lib.locale('keybinds.hud_info'),
    defaultKey = 'Z',
    onPressed = function()
        if held then return end
        held = true
        lib.cache.set('infoHeld', true)
        lib.sounds.play('scoreboard')
        update()
    end,
    onReleased = function()
        held = false
        lib.cache.set('infoHeld', false)
        update()
    end,
})
