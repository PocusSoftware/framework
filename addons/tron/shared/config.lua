return {
    Tron = {
        -- TEMP: the tron map is not done, riders start in a row on the usual platform.
        center = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        spacing = 4.0, -- metres between bikes at the start
        bike = 'shotaro',
        trailHeight = 1.2, -- metres
        -- Like Deadline the trail is a tail of limited length that follows the bike, its end
        -- fading out. A crashed rider's trail fades away and stops being deadly at once.
        trailPoints = 40, -- points kept per trail, 60 metres with `trailPointDistance`
        trailFadePoints = 12, -- oldest points of a trail that fade out towards its end
        trailVanishTime = 1.0, -- seconds a crashed rider's trail takes to fade away
        trailPointDistance = 1.5, -- metres between trail points
        trailOffset = 1.0, -- metres behind the rider the trail comes out, the back of the bike
        minSpeed = 12.0, -- m/s, bikes never slow down below this while the match runs
        respawnGrace = 3, -- seconds a respawned rider is invincible and passes through trails
        -- When time runs out with a tie, the leaders ride on in a dome around the centre that
        -- shrinks, leaving it is out. TEMP: sized for the usual platform.
        suddenDeath = {
            startRadius = 40.0, -- metres
            endRadius = 8.0, -- metres
            shrinkTime = 60, -- seconds
        },
        -- Picked up by riding through them. TEMP: spawnRadius is sized for the usual platform.
        powerups = {
            kinds = { 'boost', 'zoned', 'hop' },
            interval = 10, -- seconds between new power-ups
            max = 3, -- on the arena at once
            spawnRadius = 25.0, -- metres around the centre
            pickupRadius = 3.0, -- metres
            boostSpeed = 15.0, -- m/s added by boost
            zonedDuration = 5, -- seconds of slow motion for the rider
            zonedTimeScale = 0.5,
            hopVelocity = 8.0, -- m/s upwards, enough to clear a trail
        },
        -- The Deadline suit, worn over the saved appearance during the game. The suit, pants, shoes
        -- and helmet come in textures 0 to 10, each colour below picks its own.
        outfit = {
            components = {
                [3] = { collection = 'Male_freemode_mpLTS', drawable = 0, texture = 0 },
                [4] = { collection = 'mp_m_bikerdlc_01', drawable = 6, texture = 0 },
                [5] = { collection = '', drawable = 0, texture = 0 },
                [6] = { collection = 'mp_m_bikerdlc_01', drawable = 5, texture = 0 },
                [7] = { collection = '', drawable = 0, texture = 0 },
                [8] = { collection = '', drawable = 15, texture = 0 },
                [9] = { collection = '', drawable = 0, texture = 0 },
                [10] = { collection = '', drawable = 0, texture = 0 },
                [11] = { collection = 'mp_m_bikerdlc_01', drawable = 21, texture = 0 },
            },
            props = {
                [0] = { collection = 'mp_m_bikerdlc_01', drawable = 8, texture = 0 },
                [1] = { collection = '', drawable = -1, texture = 0 },
                [2] = { collection = '', drawable = -1, texture = 0 },
                [6] = { collection = '', drawable = -1, texture = 0 },
                [7] = { collection = '', drawable = -1, texture = 0 },
            },
        },
        -- The slots whose texture follows the rider's colour.
        outfitColored = { components = { 4, 6, 11 }, props = { 0 } },
        -- The eight Deadline colours, one per rider in join order. `hudColour` is the matching HUD
        -- colour id for the scoreboard card, `texture` the suit texture for that colour.
        -- TEMP: textures are guessed, check them in `outfitmenu` (Top colour row) and fix here.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 }, hudColour = 12, texture = 0 },
            { label = 'Green', rgb = { 60, 255, 60 }, hudColour = 18, texture = 1 },
            { label = 'Orange', rgb = { 255, 120, 0 }, hudColour = 15, texture = 2 },
            { label = 'Purple', rgb = { 150, 60, 255 }, hudColour = 21, texture = 3 },
            { label = 'Pink', rgb = { 255, 40, 200 }, hudColour = 24, texture = 4 },
            { label = 'Red', rgb = { 255, 30, 30 }, hudColour = 6, texture = 5 },
            { label = 'Blue', rgb = { 30, 110, 255 }, hudColour = 9, texture = 6 },
            { label = 'White', rgb = { 240, 240, 255 }, hudColour = 1, texture = 7 },
        },
    },
}
