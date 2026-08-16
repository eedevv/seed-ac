--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Weapon Class — portable contract ]]--

---@class SHWeapons : Module
local m = iAm('weapons')

---@class Weapon
local Weapon = {}
local __instance = {
    __index = Weapon,
    __type = "Weapon"
}

--- Constructor placeholder. Each platform driver overrides this with its own
--- signature. Calling Weapon.New(...) without a driver loaded
--- fails with a SEED.UnsupportedHelper error.
Weapon.New = SEED.UnsupportedHelper('Weapon.New',
    'platform driver missing — load weapon.game.lua')

-- Helper exposed for drivers so they can wrap the metatable consistently.
function Weapon.NewInstance()
    return setmetatable({}, __instance)
end

-- ============================================================================
-- Portable methods (signature unified across gta5/rdr3)
-- ============================================================================

function Weapon:Get(k)
    return self[k]
end

function Weapon:Set(k, v)
    self[k] = v
end

function Weapon:GetComponents(complete)
    if not IS_GTA5 then
        complete = false
    end

    local components, componentsLen = {}, 0

    if complete then
        for componentHashKey, weaponComponent in pairs(self.components) do
            local component = m.WeaponsComponents[componentHashKey]

            if component then
                weaponComponent = table.clone(weaponComponent)

                weaponComponent.nameGxt = component.nameGxt
                weaponComponent.descriptionGxt = component.descriptionGxt
                weaponComponent.type = component.type
                weaponComponent.modelHashKey = component.modelHashKey
            end

            componentsLen = componentsLen + 1
            components[componentsLen] = weaponComponent
        end
    else
        for componentHashKey, weaponComponent in pairs(self.components) do
            componentsLen = componentsLen + 1
            components[componentsLen] = weaponComponent
        end
    end

    return components
end

function Weapon:SetComponents(components, componentsByHash)
    self.components = components
    self.componentsByHash = componentsByHash
end

function Weapon:GetComponentFromHash(componentHash, complete)
    componentHash = ujoaat(componentHash)

    if not IS_GTA5 then
        complete = false
    end

    if self.componentsByHash[componentHash] then
        local weaponComponent = self.componentsByHash[componentHash]

        if complete then
            local component = m.WeaponsComponents[weaponComponent.hashKey]

            if component then
                weaponComponent = table.clone(weaponComponent)

                weaponComponent.nameGxt = component.nameGxt
                weaponComponent.descriptionGxt = component.descriptionGxt
                weaponComponent.type = component.type
                weaponComponent.modelHashKey = component.modelHashKey
            end
        end

        return weaponComponent
    end

    if self.componentsGroups then
        for i = 1, #self.componentsGroups do
            local groupHashKey = self.componentsGroups[i]
            local weaponsComponentsGroup = m.WeaponsComponentsGroupsByHash[groupHashKey]

            if weaponsComponentsGroup[componentHash] then
                return weaponsComponentsGroup[componentHash]
            end
        end
    end

    return nil
end

function Weapon:GetComponent(componentHashKey, complete)
    if type(componentHashKey) == "number" then
        return self:GetComponentFromHash(componentHashKey, complete)
    end

    if not IS_GTA5 then
        complete = false
    end

    componentHashKey = componentHashKey:lower()

    if self.components[componentHashKey] then
        local weaponComponent = self.components[componentHashKey]

        if complete then
            local component = m.WeaponsComponents[componentHashKey]

            if component then
                weaponComponent = table.clone(weaponComponent)

                weaponComponent.nameGxt = component.nameGxt
                weaponComponent.descriptionGxt = component.descriptionGxt
                weaponComponent.type = component.type
                weaponComponent.modelHashKey = component.modelHashKey
            end
        end

        return weaponComponent
    end

    if self.componentsGroups then
        for i = 1, #self.componentsGroups do
            local groupHashKey = self.componentsGroups[i]
            local weaponsComponentsGroup = m.WeaponsComponentsGroups[groupHashKey]

            if weaponsComponentsGroup[componentHashKey] then
                return weaponsComponentsGroup[componentHashKey]
            end
        end
    end

    return nil
end

function Weapon:DoesComponentExist(componentHashKey)
    return not not self:GetComponent(componentHashKey)
end

function Weapon:SetParameters(parameters)
    self.parameters = parameters
end

function Weapon:GetClipName()
    for clipName, clipCfg in pairs(GlobalCFG.WeaponsClips) do
        if clipCfg.ammo == self.ammo then
            return clipName
        end
    end
    return nil
end

function Weapon:IsClipValid(clipName)
    local clipCfg = GlobalCFG.WeaponsClips[clipName]

    if self.ammo == clipCfg.ammo then
        return true
    elseif clipCfg.weapons then
        for i = 1, #clipCfg.weapons do
            if clipCfg.weapons[i] == self.hashKey then
                return true
            end
        end
    end

    return false
end

function Weapon:GetFireRate()
    return self.fireRate or 0.0
end

setmetatable(Weapon, {
    __call = function(self, ...)
        return Weapon.New(...)
    end
})

m.Weapon = Weapon
