return {
    Sumo = {
        center = vec4(-2200.0, -1600.0, 250.0, 0.0),
        startRadius = 12.0,
        vehicles = {
            { model = 'sultan', label = 'Sultan', style = 'balanced' },
            { model = 'bifta', label = 'Bifta', style = 'agile' },
            { model = 'dominator', label = 'Dominator', style = 'power' },
            { model = 'baller', label = 'Baller', style = 'heavy' },
        },
        -- Container centres relative to the deck, heading along the long axis.
        layouts = {
            { name = 'open', barriers = {} },
            { name = 'lanes', barriers = { { 0, 8, 0 }, { 0, -8, 0 } } },
            { name = 'banks', barriers = {
                { 12, 12, 135 }, { -12, -12, 135 }, { -12, 12, 45 }, { 12, -12, 45 },
            } },
        },
        -- Each checkpoint is tested only at the buzzer. Finish at the dome centre.
        checkpointSeconds = 25,
        checkpoints = {
            { x = 10, y = 0, radius = 13 },
            { x = -8, y = 6, radius = 11 },
            { x = 0, y = -10, radius = 10 },
            { x = 8, y = 5, radius = 9 },
            { x = -10, y = 0, radius = 8 },
            { x = 0, y = 0, radius = 7 },
        },
        arena = {
            model = 'stt_prop_stunt_bblock_huge_01',
            radius = 25.0,
            floorDepth = 1.0,
            tints = { 0, 1 },
        },
        fallDepth = 4.0,
        suddenDeath = {
            startRadius = 25.0,
            endRadius = 6.0,
            remixEndRadius = 2.0,
            shrinkTime = 45,
        },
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
