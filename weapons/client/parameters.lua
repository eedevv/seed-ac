--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ WEAPON PARAMETERS SYNC ]] --
-- Full snapshot of the admin overrides on join, then deltas whenever an admin
-- saves. The damage modifier is the only parameter that has to be pushed to the
-- game, the others are read by the active weapon tick.

---@class CWeapons : SHWeapons
local m = iAm('weapons')

local applyDamageModifier = m.ApplyWeaponDamageModifier or function() end

m:OnNet('parameters:init', function(weaponsParametersOverrides)
    m.WeaponsParametersOverrides = weaponsParametersOverrides or {}

    for _, weapon in pairs(m.Weapons) do
        m.ApplyWeaponParameters(weapon)
        applyDamageModifier(weapon)
    end
end)

--- A `false` entry means the weapon was reset to its code defaults.
m:OnNet('parameters:update', function(batch)
    for weaponHashKey, overrides in pairs(batch) do
        local weapon = m.SetWeaponParametersOverrides(weaponHashKey, overrides or nil)

        if weapon then
            applyDamageModifier(weapon)
        end
    end
end)
