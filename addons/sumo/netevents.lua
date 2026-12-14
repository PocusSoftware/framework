return {
    server = {
        SUMO_PICK_VEHICLE = {
            name = 'pocus_framework:server:sumoPickVehicle',
            payload = { step = 'integer' },
        },
    },
    client = {
        SUMO_SHOW_ROUND_RESULT = {
            name = 'pocus_framework:client:sumoShowRoundResult',
            payload = { winner = 'integer?' },
        },
    },
}
