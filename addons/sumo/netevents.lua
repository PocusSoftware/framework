return {
    client = {
        SUMO_STATE = {
            name = 'pocus_framework:client:sumoState',
            payload = { running = 'boolean?', round = 'integer?', rounds = 'integer?', players = 'table?', alive = 'table?', wins = 'table?', zoneElapsed = 'number?', timeLeft = 'number?' },
        },
        SUMO_ROUND_ENDED = {
            name = 'pocus_framework:client:sumoRoundEnded',
            payload = { winner = 'integer?' },
        },
    },
}
