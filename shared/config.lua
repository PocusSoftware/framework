Config = {}

Config.WeaponWheelColor = { r = 200, g = 180, b = 60, a = 255 }
Config.ActioncooldownTime = 5000
Config.ActionProgressDuration = 2000
Config.UnlimitedAmmo = true
Config.NoRecoil = true

Config.Afk_MaxTime = 10000
Config.Afk_text =
'You have been AFK for too long. Please reconnect when you are back on your PC again.'

Config.Safezone = {
    coords = vec3(1611.0979, -1715.5298, 88.0984),
    scale = 5.0,
    color = { r = 255, g = 255, b = 0, a = 50 },
    markerType = 28,
    blipSprite = 1,
    blipColor = 1,
    blipScale = 1.0,
    blipDisplay = 4,
    blipShortRange = true,
    blipName = 'Marker Position',
}

Config.VehicleSpawn = {
    coords = vec3(1587.4729, -1696.4688, 88.1292),
    scale = 5.0,
    color = { r = 255, g = 255, b = 0, a = 50 },
    markerType = 37,
    model = 'bf400',
    TextUI = 'Press [E] to spawn a %s',
}

Config.NoRecoil = true
Config.NoSpread = true
Config.UnlimitedAmmo = true
