--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--- gta5-specific Weapon constructor + gta5-only methods.
--- See shared/classes/weapon.lua for the portable contract.

---@class SHWeapons : Module
local m = iAm('weapons')

---@class WeaponGTA5 : Weapon
local Weapon = m.Weapon

--- @class WeaponGTA5
--- @field hashKey string
--- @field hash number
--- @field nameGxt string
--- @field name string
--- @field descriptionGxt string
--- @field description string
--- @field group string
--- @field modelHashKey string
--- @field ammo string
--- @field defaultClipSize number
--- @field vehicleWeaponHashKey string
--- @field carriedInHand boolean true for handheld weapons (WeaponFlags CarriedInHand), false for vehicle-mounted ones
--- @field meleeBlade boolean true for melee weapons (WeaponFlags MeleeBlade), false for non-melee weapons
--- @field fireRate number
--- @field canRemove boolean
--- @field components table
--- @field tints table
--- @field liveryColors table
--- @field parameters table

--- Return a new instance of Weapon (gta5 signature).
--- @return WeaponGTA5
function Weapon.New(hashKey, hash, nameGxt, name, descriptionGxt, description, group, modelHashKey, options)
    ---@class WeaponGTA5 : Weapon
    local self = Weapon.NewInstance()

    options = options or {}

    self.hashKey = hashKey
    self.hash = hash
    self.nameGxt = nameGxt or "WT_UNKNOWN"
    self.name = IS_SERVER and name or "Undefined"
    self.descriptionGxt = descriptionGxt or "WTD_UNKNOWN"
    self.description = IS_SERVER and description or "Undefined"
    self.group = group or "group_unknown"
    self.modelHashKey = modelHashKey

    self.ammo = options.ammo ~= 'NULL' and options.ammo or "AMMO_UNKNOWN"
    self.defaultClipSize = options.defaultClipSize or 0
    self.vehicleWeaponHashKey = options.vehicleWeaponHashKey
    self.carriedInHand = options.carriedInHand == true
    self.meleeBlade = options.meleeBlade == true
    self.butcherBlade = options.butcherBlade == true

    self.damage = options.damage or 0
    self.fireRate = options.fireRate or 0
    self.accuracySpread = options.accuracySpread or 0
    self.recoilShakeAmplitude = options.recoilShakeAmplitude or 0
    self.recoilAccuracyMax = options.recoilAccuracyMax or 0
    self.recoilErrorTime = options.recoilErrorTime or 0
    self.weaponRange = options.weaponRange or 0
    self.lockOnRange = options.lockOnRange or 0
    self.damageFallOffRangeMin = options.damageFallOffRangeMin or 0
    self.damageFallOffRangeMax = options.damageFallOffRangeMax or 0
    self.damageFallOffModifier = options.damageFallOffModifier or 0
    self.headShotDamageModifierPlayer = options.headShotDamageModifierPlayer or 0
    self.headShotDamageModifierAI = options.headShotDamageModifierAI or 0

    if type(options.canRemove) ~= 'boolean' then
        options.canRemove = true
    end

    self.canRemove = options.canRemove

    self.components = {}
    self.tints = {}
    self.liveryColors = {}
    self.parameters = {}

    return self
end

function Weapon:SetTints(tints)
    self.tints = tints
end

function Weapon:SetLiveryColors(liveryColors)
    self.liveryColors = liveryColors
end

function Weapon:GetName(forceRefresh)
    if self.name == nil or self.name == "Undefined" or forceRefresh then
        self.name = SEED.GetLabelText(self.nameGxt, true)
    end

    if self.name == 'NULL' then
        return nil
    end

    return self.name
end

function Weapon:GetDescription(forceRefresh)
    if self.description == nil or self.description == "Undefined" or forceRefresh then
        self.description = SEED.GetLabelText(self.descriptionGxt, true)
    end

    if self.description == 'NULL' then
        return nil
    end

    return self.description
end

function Weapon:GetComponentName(componentHashKey, forceRefresh)
    local component = m.WeaponsComponents[componentHashKey]
    if component == nil then
        return nil
    end

    if component.name == nil or component.name == "Undefined" or forceRefresh then
        component.name = SEED.GetLabelText(component.nameGxt, true)
    end

    if component.name == 'NULL' then
        return nil
    end

    return component.name
end

function Weapon:GetComponentDescription(componentHashKey, forceRefresh)
    local component = m.WeaponsComponents[componentHashKey]
    if component == nil then
        return nil
    end

    if component.description == nil or component.description == "Undefined" or forceRefresh then
        component.description = SEED.GetLabelText(component.descriptionGxt, true)
    end

    if component.description == 'NULL' then
        return nil
    end

    return component.description
end

function Weapon:GetTintName(tintIndex, forceRefresh)
    local tint = self.tints[tintIndex]
    if tint == nil then
        return nil
    end

    if tint.name == nil or tint.name == "Undefined" or forceRefresh then
        tint.name = SEED.GetLabelText(tint.nameGxt, true)
    end

    if tint.name == 'NULL' then
        return nil
    end

    return tint.name
end

function Weapon:GetLiveryName(liveryIndex, forceRefresh)
    local livery = self.liveryColors[liveryIndex]
    if livery == nil then
        return nil
    end

    if livery.name == nil or livery.name == "Undefined" or forceRefresh then
        livery.name = SEED.GetLabelText(livery.nameGxt, true)
    end

    if livery.name == 'NULL' then
        return nil
    end

    return livery.name
end
