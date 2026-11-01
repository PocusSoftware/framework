return {
    Sumo = {
        -- Its own arena high above the sea, cars spawn at this height and start in a ring.
        center = vec4(-2200.0, -1600.0, 250.0, 0.0),
        startRadius = 12.0, -- metres from the centre to the start ring
        vehicle = 'sultan',
        -- A round floor of stunt blocks, every client builds it for itself. The blocks are
        -- measured in game, so any model tiles without gaps. Check in game, `IsModelInCdimage`
        -- tells in F8 when the model does not exist.
        arena = {
            model = 'stt_prop_stunt_bblock_huge_01',
            radius = 25.0, -- metres, blocks with their middle inside this make the floor
            floorDepth = 1.0, -- metres the floor's top lies below `center`
            tints = { 0, 1 }, -- texture variations, alternated like a chessboard
        },
        -- A car below `center` by this much is out.
        fallDepth = 4.0, -- metres
        -- When time runs out with more than one car left, a dome around the centre shrinks and
        -- leaving it is out.
        suddenDeath = {
            startRadius = 25.0, -- metres
            endRadius = 6.0, -- metres
            shrinkTime = 45, -- seconds
        },
        -- One colour per player in join order, painted on their car.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 }, hudColour = 12 },
            { label = 'Green', rgb = { 60, 255, 60 }, hudColour = 18 },
            { label = 'Orange', rgb = { 255, 120, 0 }, hudColour = 15 },
            { label = 'Purple', rgb = { 150, 60, 255 }, hudColour = 21 },
            { label = 'Pink', rgb = { 255, 40, 200 }, hudColour = 24 },
            { label = 'Red', rgb = { 255, 30, 30 }, hudColour = 6 },
            { label = 'Blue', rgb = { 30, 110, 255 }, hudColour = 9 },
            { label = 'White', rgb = { 240, 240, 255 }, hudColour = 1 },
        },
    },
}
