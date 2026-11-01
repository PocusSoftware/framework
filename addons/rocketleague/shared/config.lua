return {
    RocketLeague = {
        -- The arena over the sea west of the airport, streamed from `stream_enhanced/<ipl>.ymap`.
        -- The field below matches its walls and goals, move both together. Its length runs along
        -- the heading, team a defends the goal behind the centre.
        ipl = 'pocus_rocketleague',
        center = vec4(-3000.0, -3000.0, 300.0, 0.0),
        -- Sized for 4 v 4, in a real pitch's proportions.
        fieldLength = 130.0, -- metres, goal line to goal line
        fieldWidth = 83.5, -- metres, the ball also bounces off invisible side and end walls
        -- The goal posts stand 18 m apart and 9 m high, a ball counts a little inside them.
        goalWidth = 17.0, -- metres
        goalDepth = 5.5, -- metres behind the goal line
        goalHeight = 8.5, -- metres
        fallDepth = 4.0, -- metres below the field a car or the ball counts as fallen off
        kickoffDistance = 15.0, -- metres from the centre to a team's kickoff row
        spacing = 5.0, -- metres between cars of a team at kickoff
        spawnHeight = 1.0, -- metres above the floor a car is placed at, it drops onto it
        -- Picked in the lobby for the whole game, the first is the default. Every car boosts the
        -- same way, `handling` overrides CHandlingData fields of that car, see SET_VEHICLE_HANDLING_FLOAT.
        vehicles = {
            { model = 'sultan', label = 'Sultan' },
            {
                model = 'voltic2',
                label = 'Rocket Voltic',
                -- TEMP: guessed to make it drive like the Sultan, tune after testing.
                handling = {
                    fInitialDriveForce = 0.36,
                    fInitialDriveMaxFlatVel = 165.0,
                    fDriveInertia = 1.0,
                    fTractionCurveMax = 2.6,
                    fTractionCurveMin = 2.4,
                    fSteeringLock = 40.0,
                    fLowSpeedTractionLossMult = 0.6,
                },
            },
            {
                model = 'raiden',
                label = 'Raiden',
                -- Steam jets out of the four wheels for `beamTime` seconds after every jump.
                jumpBeams = true,
                -- Boosting blows a steam burst out under the rear bumper, pointing backwards,
                -- instead of nitrous flames.
                boostSteam = { offset = vec3(0.0, -2.4, -0.35), rotation = vec3(90.0, 0.0, 0.0) },
                -- TEMP: guessed to make it drive like the Sultan, tune after testing.
                handling = {
                    fInitialDriveForce = 0.36,
                    fInitialDriveMaxFlatVel = 165.0,
                    fTractionCurveMax = 2.6,
                    fTractionCurveMin = 2.4,
                    fSteeringLock = 40.0,
                },
            },
        },
        beamTime = 0.6, -- seconds the jump's steam beams last
        -- Mod types maxed out on every car, see SET_VEHICLE_MOD: engine, brakes, transmission,
        -- suspension, then spoiler, bumpers, skirts, exhaust, grille, hood and roof.
        tuning = { 11, 12, 13, 15, 0, 1, 2, 3, 4, 6, 7, 10 },
        -- Check in game, `IsModelInCdimage` tells in F8 when the model does not exist.
        ball = 'stt_prop_stunt_soccer_ball',
        ballMass = nil, -- kg, nil keeps the model's own physics
        jumpVelocity = 5.0, -- m/s upwards
        doubleJumpWindow = 1.5, -- seconds after a jump the second one can follow
        dodgeVelocity = 9.0, -- m/s a second jump with a direction held pushes the car that way
        flipTime = 0.65, -- seconds a dodge turns the car for
        flipAngle = math.pi * 2, -- radians a dodge turns the car in total
        maxSpin = 5.5, -- radians per second the air control spins the car at most
        grip = 8.0, -- how fast sideways sliding dies off on the ground, higher grips harder
        -- A jump while on the roof or side flips the car back onto its wheels.
        upright = {
            threshold = 0.3, -- the car's up vector pointing less up than this counts as capsized
            groundHeight = 1.5, -- metres, only counts as capsized this close to the ground
            lift = 4.0, -- m/s upwards
            spin = 5.0, -- radians per second the car rolls back over
        },
        -- Drift while shift is held, turning in harder with the steering.
        superslide = {
            turnRate = 2.6, -- radians per second the car turns in while steering, at `fullSpeed`
            minSpeed = 2.0, -- m/s, slower cars do not slide-turn, no spinning on the spot
            fullSpeed = 12.0, -- m/s, the turn grows with the speed up to this
            grip = 1.0, -- sideways grip while shift is held, much lower so the car drifts
        },
        boost = {
            max = 100,
            drain = 50, -- per second while boosting
            regen = 10, -- per second
            cooldown = 3, -- seconds an empty boost can not be used or refill
            acceleration = 20.0, -- m/s per second
            maxSpeed = 40.0, -- m/s, boost stops adding speed above this
        },
        teams = {
            a = { rgb = { 30, 110, 255 }, hudColour = 9 }, -- labels in locales/en.json, rocketleague.teams
            b = { rgb = { 255, 120, 0 }, hudColour = 15 },
        },
    },
}
