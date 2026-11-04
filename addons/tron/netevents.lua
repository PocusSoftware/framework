return {
    client = {
        TRON_STATE = {
            name = 'pocus_framework:client:tronState',
            payload = { running = 'boolean?', riders = 'table?', lives = 'table?', ready = 'table?', pickups = 'table?', zoneElapsed = 'number?', timeLeft = 'number?' },
        },
        TRON_CRASHED = {
            name = 'pocus_framework:client:tronCrashed',
            payload = {},
        },
        TRON_POWERUP = {
            name = 'pocus_framework:client:tronPowerup',
            payload = { kind = 'string' },
        },
    },
}
