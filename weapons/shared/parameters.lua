--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ WEAPON PARAMETERS ]] --
-- Admin-configurable weapon settings. `weapon.parameters` holds the effective
-- values: the code defaults below merged with the overrides persisted in the
-- `weapons_settings` collection. Only fields an admin changed are stored, so
-- weapons streamed by addon resources keep working off the defaults.

---@class SHWeapons : Module
local m = iAm('weapons')

---@type table<string, table> raw database overrides, keyed by lowercase hashKey
m.WeaponsParametersOverrides = {}

m.WeaponParameterFields = {
    recoil = { type = 'number', min = 0.0, max = 100.0 },
    anim = { type = 'boolean' },
    damageModifier = { type = 'number', min = 0.0, max = 100.0 },
    infiniteAmmo = { type = 'boolean' },
    safezoneAllowed = { type = 'boolean' },
    blockedInput = { type = 'table' },
    icon = { type = 'string', maxLength = 100 },
    canRemove = { type = 'boolean' }
}

m.MAX_BLOCKED_INPUTS = 20
m.MAX_INPUT_ID = 400

-- Shared with every weapon of the group, never mutated in place.
local GROUP_BLOCKED_INPUTS <const> = {
    ['group_heavy'] = { 21, 22 },
    ['group_sniper'] = { 21, 22 },
    ['group_rifle'] = { 22 },
    ['group_mg'] = { 22 },
    ['group_shotgun'] = { 22 }
}

---@param inputIds table
---@return boolean
local function isValidInputList(inputIds)
    if #inputIds > m.MAX_BLOCKED_INPUTS or Utils.Table.Length(inputIds) ~= #inputIds then
        return false
    end

    local seen = {}

    for i = 1, #inputIds do
        local inputId = inputIds[i]

        if type(inputId) ~= 'number' or inputId ~= math.floor(inputId) or inputId < 0 or inputId > m.MAX_INPUT_ID or seen[inputId] then
            return false
        end

        seen[inputId] = true
    end

    return true
end

--- Shared by the admin menu and the save callback so both apply the same rules.
---@return any value nil when invalid or not worth persisting
function m.SanitizeWeaponParameter(field, value)
    local fieldCfg = m.WeaponParameterFields[field]

    if not fieldCfg or type(value) ~= fieldCfg.type then
        return nil
    end

    if fieldCfg.type == 'number' then
        return (value == value and value >= fieldCfg.min and value <= fieldCfg.max) and Utils.Math.Round(value, 2) or nil
    end

    if fieldCfg.type == 'string' then
        return (value ~= '' and value:len() <= fieldCfg.maxLength) and value or nil
    end

    if fieldCfg.type == 'table' then
        return isValidInputList(value) and value or nil
    end

    return value
end

---@param weapon WeaponGTA5|WeaponRDR3
---@return table
function m.GetWeaponDefaultParameters(weapon)
    local itemName = weapon.hashKey:lower()

    return {
        anim = true,
        canRemove = true,
        -- Spelled out rather than left nil so the save diff can drop them.
        infiniteAmmo = false,
        safezoneAllowed = false,
        scoped = weapon.group == 'group_sniper',
        blockedInput = GROUP_BLOCKED_INPUTS[weapon.group],
        icon = (m.WEAPONS_ICONS and m.WEAPONS_ICONS[itemName]) or ('weapons/%s'):format(itemName:gsub('^weapon_', ''))
    }
end

---@param weapon WeaponGTA5|WeaponRDR3
---@return number
function m.GetWeaponItemWeight(weapon)
    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]

    if not weapon.canRemove or not weaponGroupCfg then
        return 0.0
    end

    return Utils.Math.Round(weaponGroupCfg.weight, 2)
end

--- Registered lazily so enabling canRemove at runtime still creates the plan.
---@param weapon WeaponGTA5|WeaponRDR3
function m.RegisterWeaponBlueprintItem(weapon)
    local itemName = weapon.hashKey:lower()
    local blueprintItemName = ('%s_blueprint'):format(itemName)

    if SEED.DoesItemExist(blueprintItemName) then
        return
    end

    local overrides = m.WeaponsParametersOverrides[itemName]
    local iconBase = (overrides and overrides.icon) or (m.WEAPONS_ICONS and m.WEAPONS_ICONS[itemName]) or itemName

    SEED.RegisterItem(blueprintItemName, ('Plan de %s'):format(weapon:GetName() or itemName), {
        category = 'weapon',
        icon = ('%s_blueprint'):format(iconBase),
        weight = 0.05
    })
end

--- Recompute `weapon.parameters` from the stored overrides and push the item
--- related ones onto the registered inventory item, if it exists yet.
---@param weapon WeaponGTA5|WeaponRDR3
function m.ApplyWeaponParameters(weapon)
    local itemName = weapon.hashKey:lower()
    local parameters = m.GetWeaponDefaultParameters(weapon)
    local overrides = m.WeaponsParametersOverrides[itemName]

    if overrides then
        for field in pairs(m.WeaponParameterFields) do
            if overrides[field] ~= nil then
                parameters[field] = overrides[field]
            end
        end
    end

    weapon:SetParameters(parameters)
    weapon.canRemove = parameters.canRemove

    local item = SEED.GetItem(itemName)
    if not item then
        return
    end

    local properties = {
        icon = parameters.icon,
        weight = m.GetWeaponItemWeight(weapon),
        canRemove = weapon.canRemove
    }

    item:Update(properties)

    if weapon.canRemove then
        m.RegisterWeaponBlueprintItem(weapon)
    end
end

---@param overrides table|nil nil resets the weapon to its code defaults
---@return WeaponGTA5|WeaponRDR3|nil
function m.SetWeaponParametersOverrides(weaponHashKey, overrides)
    weaponHashKey = weaponHashKey:lower()
    m.WeaponsParametersOverrides[weaponHashKey] = overrides

    local weapon = m.Weapons[weaponHashKey]
    if weapon then
        m.ApplyWeaponParameters(weapon)
    end

    return weapon
end
