--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironment
local m = iAm('environment')

-- Grab snowball --
m:Thread(function()
    local wasXmas = false

    while true do
        if IsNextWeatherType('XMAS') then -- check for xmas weather type
            if not wasXmas then
                wasXmas = true

                SetForceVehicleTrails(true)
                SetForcePedFootstepsTracks(true)

                WaterOverrideSetStrength(3.0)

                RequestScriptAudioBank('ICE_FOOTSTEPS', false)
                RequestScriptAudioBank('SNOW_FOOTSTEPS', false)

                RequestNamedPtfxAsset('core_snow')

                while not HasNamedPtfxAssetLoaded('core_snow') do
                    Wait(0)
                end

                UseParticleFxAsset('core_snow')

                RequestAnimDict('anim@mp_snowball')
            end

            if IsControlJustPressed(0, 47 --[[INPUT_DETONATE]]) then
                local Player = CPlayer()
                local pedParachuteState = GetPedParachuteState(Player.Ped)

                if
                    Player.Exist and not Player.Dead and Player.OnFoot and not IsPedRagdoll(Player.Ped) and pedParachuteState ~= 1 and pedParachuteState ~= 2 and
                    not IsPedRunning(Player.Ped) and not IsPedSprinting(Player.Ped) and not IsPedUsingAnyScenario(Player.Ped) and not IsPedInCover(Player.Ped, false) and
                    (Player.Weapon == `weapon_unarmed` or Player.Weapon == `weapon_snowball`) and not IsAimCamActive() and not IsPedShooting(Player.Ped) and
                    IsCollisionMarkedOutside(Player.Coords) and not IsHelpMessageBeingDisplayed()
                then
                    TaskPlayAnim(Player.Ped, 'anim@mp_snowball', 'pickup_snowball', 8.0, 8.0, -1, 0, 0.0, false, false, false)
                    Wait(1950)
                    GiveWeaponToPed(Player.Ped, `weapon_snowball`, 2, false, true)
                end
            end

            Wait(0)
        else
            if wasXmas then
                RemoveAnimDict('anim@mp_snowball')

                RemoveNamedPtfxAsset('core_snow')

                ReleaseNamedScriptAudioBank('ICE_FOOTSTEPS')
                ReleaseNamedScriptAudioBank('SNOW_FOOTSTEPS')

                WaterOverrideSetStrength(0.0)

                SetForceVehicleTrails(false)
                SetForcePedFootstepsTracks(true)

                wasXmas = false
            end

            Wait(1000)
        end
    end
end)