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
        PROPHUNT_PLAY_TAUNT = {
            name = 'pocus_framework:client:prophuntPlayTaunt',
            payload = { player = 'integer', sound = 'integer' },
        },
        PROPHUNT_SHOW_HIT = {
            name = 'pocus_framework:client:prophuntShowHit',
            payload = { target = 'integer', hunter = 'integer' },
        },
    },
}
