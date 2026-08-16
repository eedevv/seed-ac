--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')
local CFG = m:CFG()

---@type CWeapons
local weaponsMod = Modules.Get('weapons')

local droppedLoots = {}

m:OnNet('createDroppedLoots', function(_droppedLoots)
    local playerRoutingBucket = CPlayer().RoutingBucket

    for i = 1, #_droppedLoots do
        local droppedLoot = _droppedLoots[i]

        if droppedLoot.routingBucket == playerRoutingBucket then
            local droppedLootId = droppedLoot.id
            droppedLoot.id = nil

            droppedLoots[droppedLootId] = droppedLoot

            m:Emit('createdDroppedLoot', droppedLootId, droppedLoot)
        end
    end
end)

m:OnNet('updateDroppedLoots', function(_droppedLoots)
    for droppedLootId, droppedLoot in pairs(droppedLoots) do
        if droppedLoot.object then
            GAME.DeleteEntity(droppedLoot.object)
            droppedLoot.object = nil
        end

        droppedLoots[droppedLootId] = nil
    end

    for i = 1, #_droppedLoots do
        local droppedLoot = _droppedLoots[i]

        local droppedLootId = droppedLoot.id
        droppedLoot.id = nil

        droppedLoots[droppedLootId] = droppedLoot
    end
end)

local function removeDroppedLoot(id)
    local droppedLoot = droppedLoots[id]
    if not droppedLoot then
        return
    end

    if droppedLoot.object then
        GAME.DeleteEntity(droppedLoot.object)
        droppedLoot.object = nil
    end

    droppedLoots[id] = nil
end

m:OnNet('removeDroppedLoot', function(id)
    if type(id) == 'table' then
        for i = 1, #id do
            removeDroppedLoot(id[i])
        end

        return
    end

    removeDroppedLoot(id)
end)

m:Thread(function()
    while true do
        Wait(500)
        local playerCoords = CPlayer().Coords

        for droppedLootId, droppedLoot in pairs(droppedLoots) do
            local distance = #(playerCoords - droppedLoot.coords)
            if distance <= 50.0 and not droppedLoot.object then
                local droppedLootItem = droppedLoot.item
                local droppedLootItemName = droppedLootItem.name
                local object = nil
                local objectPlacement = { rot = vec3(0.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.0) }
                local placeOnGround = true -- Automatic placement of the prop

                if droppedLootItem.category == 'weapon' then
                    local weapon = weaponsMod.GetWeapon(droppedLootItem.name)
                    local freeWeaponAsset = GAME.RequestWeaponAsset(weapon.hash)

                    local components, componentsLen = {}, 0
                    local tintIdx = droppedLootItem.extra.tintIdx or -1
                    local customModel = 0

                    for k, v in pairs(droppedLoot.item.extra) do
                        if string.sub(k, 1, 3) == 'cs:' then
                            local componentName = string.sub(k, 4)
                            local weaponComponent = weapon:GetComponent(componentName, true)

                            if weaponComponent then
                                componentsLen = componentsLen + 1
                                components[componentsLen] = weaponComponent.hash

                                if weaponComponent.type == 'CWeaponComponentVariantModelInfo' then
                                    customModel = GetHashKey(weaponComponent.modelHashKey)
                                end
                            end
                        end
                    end

                    local coords = droppedLoot.coords
                    object = CreateWeaponObject(weapon.hash, 0, coords.x, coords.y, coords.z, true, 1.0, customModel, false, true)
                    FreezeEntityPosition(object, true)
                    SetEntityCollision(object, false)
                    droppedLoot.object = object

                    placeOnGround = false
                    objectPlacement = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.02) }

                    for i = 1, componentsLen do
                        local componentHash = components[i]

                        local weaponComponentModel = GetWeaponComponentTypeModel(componentHash)
                        local freeModel = GAME.RequestModel(weaponComponentModel)
                        GiveWeaponComponentToWeaponObject(object, componentHash)
                        freeModel()
                    end

                    freeWeaponAsset()
                else
                    local placement = CFG.DroppableItemsModelsPlacement[droppedLootItemName]
                    if placement then
                        placeOnGround = false
                        objectPlacement = placement
                    end

                    object = GAME.SpawnObject(droppedLoot.objectModel or m.GetDefaultItemModel(), droppedLoot.coords, false, false, true, false)
                    FreezeEntityPosition(object, true)
                    SetEntityCollision(object, false)
                    droppedLoot.object = object
                end

                if not placeOnGround then
                    local foundGround, groundZ, normal = GetGroundZAndNormalFor_3dCoord(droppedLoot.coords.x, droppedLoot.coords.y, droppedLoot.coords.z+0.98)
                    if foundGround then
                        local rot = normal + objectPlacement.rot
                        local coords = vec3(droppedLoot.coords.x, droppedLoot.coords.y, groundZ) + objectPlacement.offset
                        SetEntityCoords(object, coords.x, coords.y, coords.z)
                        SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)

                        goto skip
                    end
                end

                PlaceObjectOnGroundProperly_2(object)
                local rot = objectPlacement.rot
                SetEntityRotation(object, rot.x, rot.y, rot.z, rageE.EulerRotOrder.YXZ, false)
                :: skip ::
            elseif distance > 70.0 and droppedLoot.object then
                GAME.DeleteEntity(droppedLoot.object)
                droppedLoot.object = nil
            end
        end
    end
end)

function m.GetPickupAsItem(droppedLootId, droppedLoot)
    return {
        name = droppedLoot.name,
        category = droppedLoot.category,
        label = droppedLoot.label,
        icon = droppedLoot.icon,
        amount = droppedLoot.amount,
        uniqueId = droppedLoot.uniqueId,
        extra = droppedLoot.extra,
        cannotPickAmount = true,
        metaUi = { pickupId = droppedLootId }
    }
end

function m.GetNearestPickupsAsItems(dist)
    local invItems = {}
    local playerCoords = CPlayer().Coords

    for droppedLootId, droppedLoot in pairs(droppedLoots) do
        if #(playerCoords - droppedLoot.coords) < dist then
            invItems[#invItems + 1] = m.GetPickupAsItem(droppedLootId, droppedLoot.item)
        end
    end

    return invItems
end