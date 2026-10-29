--- GTA's own frontend sounds for every UI moment, by name. Most come from the GTA Online mode
--- they belong to: Deadline for tron, Sumo for sumo, Bomb Ball for car football.

---@type table<string, { name: string, set: string }>
local SOUNDS <const> = {
    countdown = { name = '3_2_1', set = 'HUD_MINI_GAME_SOUNDSET' },
    go = { name = 'GO', set = 'HUD_MINI_GAME_SOUNDSET' },
    timerWarning = { name = '10_SEC_WARNING', set = 'HUD_MINI_GAME_SOUNDSET' },
    timerTick = { name = 'TIMER', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    winner = { name = 'WINNER', set = 'CELEBRATION_SOUNDSET' },
    loser = { name = 'LOSER', set = 'CELEBRATION_SOUNDSET' },
    flash = { name = 'SCREEN_FLASH', set = 'CELEBRATION_SOUNDSET' },
    wasted = { name = 'MP_Flash', set = 'WastedSounds' },
    kill = { name = 'Enemy_Killed_1p', set = 'dlc_xm_hata_Sounds' },
    rankUp = { name = 'RANK_UP', set = 'HUD_AWARDS' },
    upgrade = { name = 'MEDAL_UP', set = 'HUD_MINI_GAME_SOUNDSET' },
    team = { name = 'CHARACTER_SELECT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    role = { name = 'MP_AWARD', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    scoreboard = { name = 'LEADER_BOARD', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    banner = { name = 'Shard_Disappear', set = 'GTAO_FM_Events_Soundset' },
    roundStart = { name = 'Round_Start', set = 'DLC_LOW2_Sumo_Soundset' },
    roundEnd = { name = 'Round_End', set = 'DLC_LOW2_Sumo_Soundset' },
    vehicleOut = { name = 'Vehicle_Destroyed', set = 'DLC_LOW2_Sumo_Soundset' },
    crash = { name = 'Crash', set = 'DLC_Biker_DL_Sounds' },
    boost = { name = 'Use_Boost', set = 'DLC_Biker_DL_Sounds' },
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    zoned = { name = 'Use_Zoned', set = 'DLC_Biker_DL_Sounds' },
    pickup = { name = 'PICK_UP', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    goal = { name = 'Score_Goal', set = 'DLC_AW_BB_Sounds' },
    ballPop = { name = 'Bomb_Ball_Explode', set = 'DLC_AW_BB_Sounds' }, -- TEMP: check in game
    kickoff = { name = 'Period_Start', set = 'DLC_AW_BB_Sounds' },
    periodOver = { name = 'Period_Over', set = 'DLC_AW_BB_Sounds' },
    navUpDown = { name = 'NAV_UP_DOWN', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    navLeftRight = { name = 'NAV_LEFT_RIGHT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    select = { name = 'SELECT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    back = { name = 'BACK', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
}

---@param key string a key of `SOUNDS`
local function play(key)
    local sound = SOUNDS[key]
    if sound then
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    end
end

---@type table<string, integer> timer -> last whole second a warning played for
local lastWarned = {}

--- Beeps like a GTA Online job timer: a warning at 10 seconds left, a tick every second of
--- the last 5. Call it every frame with the time left of the timer named `timer`.
---@param timer string
---@param msLeft number
local function timerWarning(timer, msLeft)
    local seconds = math.ceil(msLeft / 1000)
    if seconds == lastWarned[timer] or seconds <= 0 then return end
    lastWarned[timer] = seconds

    if seconds == 10 then
        play('timerWarning')
    elseif seconds <= 5 then
        play('timerTick')
    end
end

return {
    play = play,
    timerWarning = timerWarning,
}
