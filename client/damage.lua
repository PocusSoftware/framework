local Config = require('client.config')

local DAMAGE_DISPLAY_MS <const> = Config.Damage.displayDuration
local TEXT_SCALE <const> = Config.Damage.textScale
local TEXT_FONT <const> = Config.Damage.textFont
local HIT_COLORS <const> = Config.Damage.hitColors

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
