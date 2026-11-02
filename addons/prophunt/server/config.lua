return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        prophunt = {
            kill = { xp = { min = 15, max = 35 } },
            win = { xp = { min = 150, max = 200 } },
        },
    },

    Prophunt = {
        rounds = 4, -- even, so everyone hunts and hides as often
        hideTime = 30, -- seconds the hunters wait blind while the props hide
        seekTime = 180, -- seconds the hunters have to find every prop, 0 for endless
        roundEndDelay = 4, -- seconds between the last prop found and the next round
        respawnDelay = 2, -- seconds until a hunter who shot themselves, or a found prop, is back
        hitDamage = 10, -- health a hit on a disguise takes, a prop has about 50
        shotRange = 120.0, -- metres a hunter may be from the prop they hit
        shotInterval = 60, -- ms between two hits of one hunter, faster than any loadout weapon fires
        tauntCooldown = 3, -- seconds between two taunts of one prop
        autoTauntInterval = 25, -- seconds a hidden prop is quiet until it taunts on its own
    },
}
