local Config = require('core.client.config')
local SharedConfig = require('core.shared.config')

local DAMAGE_DISPLAY_MS <const> = Config.Damage.displayDuration
local TEXT_SCALE <const> = Config.Damage.textScale
local TEXT_FONT <const> = Config.Damage.textFont
local HIT_COLORS <const> = Config.Damage.hitColors
local SHOP_WEAPONS <const> = SharedConfig.WeaponShop.weapons

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function displayDamageText(damage, hitType, hitCoords)
    local startTime = GetGameTimer()
    local color = HIT_COLORS[hitType]
    local damageStr = tostring(damage)

    while GetGameTimer() - startTime < DAMAGE_DISPLAY_MS do
        SetDrawOrigin(hitCoords.x, hitCoords.y, hitCoords.z)
        SetTextScale(TEXT_SCALE, TEXT_SCALE)
        SetTextFont(TEXT_FONT)
        SetTextColour(color.r, color.g, color.b, color.a)
        SetTextOutline()
        SetTextCentre(true)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(damageStr)
        EndTextCommandDisplayText(0.0, 0.0)
        ClearDrawOrigin()
        Wait(0)
    end
end

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function onShowDamage(damage, hitType, hitCoords)
    CreateThread(function()
        displayDamageText(damage, hitType, hitCoords)
    end)
end

lib.onClient(lib.CLIENT_EVENT.DAMAGE_DEALT, function(payload)
    onShowDamage(payload.damage, payload.hitType --[[@as 'armor'|'health']], payload.hitCoords)
end)

-- Hits the server deals for the game, e.g. a headshot in Headshot Only or a shot disguise in
-- Prop Hunt.
lib.onClient(lib.CLIENT_EVENT.DAMAGE_TAKEN, function(payload)
    ApplyDamageToPed(lib.cache.ped, payload.damage, false)
end)

---@type table<integer, true> weapons whose damage is off in modes that deal every hit themselves
local mutedWeapons = {}

---@param weapon integer?
local function muteWeapon(weapon)
    if weapon == nil or mutedWeapons[weapon] then return end
    mutedWeapons[weapon] = true
    SetWeaponDamageModifier(weapon, 0.0)
end

--- Shop weapons are never part of a loadout, so they are muted on their own list.
--- In modes with `noWeaponDamage` (Headshot Only, Prop Hunt) the own weapons deal no damage,
--- the server deals the hits. A hit it cancelled would otherwise still show on the shooter's screen.
---@param game ClientPayload.GameState?
local function applyNoWeaponDamage(game)
    if game?.noWeaponDamage then
        for _, weapon in ipairs(SHOP_WEAPONS) do
            muteWeapon(joaat(weapon.hash) & 0xFFFFFFFF)
        end
        for _, name in ipairs(lib.cache.loadout or {}) do
            muteWeapon(joaat(name) & 0xFFFFFFFF)
        end
        muteWeapon(lib.cache.weapon)
        return
    end

    for weapon in pairs(mutedWeapons) do
        SetWeaponDamageModifier(weapon, 1.0)
    end
    mutedWeapons = {}
end

lib.onCache('game', applyNoWeaponDamage)

--- A mode's `damageMultiplier` scales the own weapon and melee hits, the shooter's client
--- decides the damage.
lib.onCache('game', function(game)
    local multiplier = game?.damageMultiplier or 1.0
    SetPlayerWeaponDamageModifier(lib.cache.playerId, multiplier)
    SetPlayerMeleeWeaponDamageModifier(lib.cache.playerId, multiplier)
end)

-- A mode's loadout is muted as it is given, before the first shot.
lib.onCache('loadout', function()
    applyNoWeaponDamage(lib.cache.game)
end)

lib.onCache('weapon', function(weapon)
    if lib.cache.game?.noWeaponDamage then
        muteWeapon(weapon)
    end
end)
