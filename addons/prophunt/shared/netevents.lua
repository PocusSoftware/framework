return {
    server = {
        PROPHUNT_PROP_PICKED = {
            name = 'pocus_framework:server:prophuntPropPicked',
            payload = { index = 'integer', variation = 'integer' },
        },
        PROPHUNT_PLACED = {
            name = 'pocus_framework:server:prophuntPlaced',
            payload = { placed = 'boolean', heading = 'number' },
        },
        PROPHUNT_SHOT = {
            name = 'pocus_framework:server:prophuntShot',
            payload = { target = 'integer' },
        },
        PROPHUNT_TAUNT = {
            name = 'pocus_framework:server:prophuntTaunt',
            payload = { sound = 'integer' },
        },
    },

    client = {
        PROPHUNT_STATE = {
            name = 'pocus_framework:client:prophuntState',
            payload = { running = 'boolean?', hiding = 'boolean?', round = 'integer?', rounds = 'integer?', hideLeft = 'number?', timeLeft = 'number?', sides = 'table?', props = 'table?', found = 'table?', wins = 'table?' },
        },
        PROPHUNT_TAUNTED = {
            name = 'pocus_framework:client:prophuntTaunted',
            payload = { player = 'integer', sound = 'integer' },
        },
        PROPHUNT_HIT = {
            name = 'pocus_framework:client:prophuntHit',
            payload = { target = 'integer', hunter = 'integer' },
        },
    },
}
