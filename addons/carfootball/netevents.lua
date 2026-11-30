return {
    server = {
        ROCKET_VEHICLE_PICKED = {
            name = 'pocus_framework:server:rocketVehiclePicked',
            payload = { index = 'integer' },
        },
    },

    client = {
        ROCKET_CELEBRATE_GOAL = {
            name = 'pocus_framework:client:rocketCelebrateGoal',
            payload = { team = 'string', coords = 'vector3' },
        },
    },
}
