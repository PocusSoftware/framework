-- kill all idle animations
-- https://discord.com/channels/192358910387159041/1219992387833561119/1378539475960991825
CreateThread(function()
    while true do
        SetIkTarget(PlayerPedId(), 1, PlayerPedId(), 12844, 0.0, 0.0, 0.0, 0, -1, -1) -- Kill head to cam heading movement
        ForcePedMotionState(PlayerPedId(), `MotionState_None`, false, 1, true)
        Wait(0)
    end
end)

-- https://discord.com/channels/192358910387159041/1219992387833561119/1277765494140567552
--[[ x-cfx-game-view Render a game view in NUI via object type

const container = document.createElement('div');
container.style.cssText = 'position:fixed; top:50%; left:50%; transform:translate(-50%,-50%); display:flex; gap:20px;'; // just div it

const leftScreen = document.createElement('object');
leftScreen.type = 'application/x-cfx-game-view';
leftScreen.style.width = Math.floor(window.innerWidth / 3)
leftScreen.style.height = Math.floor(window.innerHeight / 3)

const rightScreen = document.createElement('object');
rightScreen.type = 'application/x-cfx-game-view';
rightScreen.style.width = Math.floor(window.innerWidth / 3)
rightScreen.style.height = Math.floor(window.innerHeight / 3)

container.appendChild(leftScreen);
container.appendChild(rightScreen);
document.body.appendChild(container);

window.addEventListener('resize', () => { // reeeesizeee
    const newWidth = Math.floor(window.innerWidth / 3);
    const newHeight = Math.floor(window.innerHeight / 3);
    leftScreen.style.width = rightScreen.style.width = `${newWidth}px`;
    leftScreen.style.height = rightScreen.style.height = `${newHeight}px`;
});


We can create multiple game views with ease, no webgl shaders

If you want to use glsl shader version checkout https://github.com/gtasnail/fivem-glsl/
 *]]

-- This flag is used to disable ragdoll upon vehicle impact
-- https://discord.com/channels/192358910387159041/1219992387833561119/1247350334028779562
DontActivateRagdollFromAnyPedImpact = 89
DisableHelmetArmor = 438
SetPedConfigFlag(PlayerPedId(), 106, true)

-- https://discord.com/channels/192358910387159041/1219992387833561119/1228128780313170022

-- https://discord.com/channels/192358910387159041/1219992387833561119/1228116632644223058

-- Disable every stealth kill animations:
local stealthKills = {
    'ACT_stealth_kill_a',
    'ACT_stealth_kill_weapon',
    'ACT_stealth_kill_b',
    'ACT_stealth_kill_c',
    'ACT_stealth_kill_d',
    'ACT_stealth_kill_a_gardener',
}

CreateThread(function()
    for _, killName in ipairs(stealthKills) do
        local hash = GetHashKey(killName)
        RemoveStealthKill(hash, false)
    end
end)

-- https://discord.com/channels/192358910387159041/1219992387833561119/1225780422470799432

-- https://discord.com/channels/192358910387159041/1219992387833561119/1224296191320395786
CreateThread(function()
    NetworkSetLocalPlayerSyncLookAt(true)
end)
