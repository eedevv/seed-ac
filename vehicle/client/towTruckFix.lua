--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---
--- Created by MRV.
--- DateTime: 28/04/2024 16:27
---
--[[
    The goal of this patch is to fix vehicles attached to a tow truck hook getting detached
    This bug happens when the tow truck and the attached vehicle are owned by a different person
    This will probably be fixed one day but as of now (05/06/2024), this bug is still here so we need to fix it ourselves
]]

---@class CVehicle : SHVehicle
local m = iAm('vehicle')

local TOW_TRUCK_MODELS <const> = {
    [`towtruck`] = true
}

local handledTowTrucks = {}

local function createAttachedVehicle(towTruck, value)
    local vehicle = GAME.SpawnVehicle(value[1], GetOffsetFromEntityInWorldCoords(towTruck, 0.0, -8.0, 0.0), value[2])
    handledTowTrucks[NetworkGetNetworkIdFromEntity(towTruck)] = vehicle

    -- Setup vehicle
    SetVehicleOnGroundProperly(vehicle)
    GAME.SetEntityProperties(vehicle, value[3])
    SetEntityInvincible(vehicle, true)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetVehicleDoorsLocked(vehicle, 2)

    Wait(100)
    AttachVehicleToTowTruck(towTruck, vehicle, false, 0.0, 0.0, 0.0)

    IO.Debug('Created tow truck attached vehicle', towTruck, vehicle)
end

-- Detect when a vehicle get attached to/detached from player tow truck
m:Thread(function()
    -- Maybe ignore for some time to let the server handle this
    while true do
        Wait(250)

        local playerVehicle = CPlayer().Vehicle

        -- Check if player vehicle is a networked tow truck
        if playerVehicle == 0 or not TOW_TRUCK_MODELS[GetEntityModel(playerVehicle)] or not NetworkGetEntityIsNetworked(playerVehicle) then
            goto continue
        end

        local towTruckState = Entity(playerVehicle).state
        local attachedVehicle = GetEntityAttachedToTowTruck(playerVehicle)

        if not towTruckState.towTruckAttachedVehicle then
            -- Check if an empty networked vehicle is attached to it
            if attachedVehicle == 0 or not NetworkGetEntityIsNetworked(attachedVehicle) --[[ or not GAME.IsVehicleEmpty(attachedVehicle) ]] then
                goto continue
            end

            if IsEntityOnFire(attachedVehicle) or IsEntityDead(attachedVehicle) then
                DetachVehicleFromTowTruck(playerVehicle, attachedVehicle)
                GAME.Notification('Vous ~r~ne pouvez pas~s~ remorquer un véhicule en feu/qui a brûlé.')
                goto continue
            end

            local vehicleNet = NetworkGetNetworkIdFromEntity(attachedVehicle)
            m:Emit('vehicleAttachedToTowTruck', vehicleNet, attachedVehicle, NetworkGetNetworkIdFromEntity(playerVehicle))
        elseif attachedVehicle == 0 and towTruckState.towTruckAttachedVehicle then
            m:Emit('vehicleDetachedFromTowTruck', NetworkGetNetworkIdFromEntity(playerVehicle))
        end

        ::continue::
    end
end)

m:On('vehicleAttachedToTowTruck', function(vehicleNet, vehicle, towTruckNet)
    m:EmitServer('attachVehicleToTowTruck', vehicleNet, GAME.GetEntityProperties(vehicle), towTruckNet)
end)

m:On('vehicleDetachedFromTowTruck', function(towTruckNet)
    local vehicle = handledTowTrucks[towTruckNet]
    if not vehicle then return end

    m:EmitServer('detachVehicleFromTowTruck', towTruckNet, GetEntityCoords(vehicle), GetEntityHeading(vehicle))
end)

m:Thread(function()
    while true do
        -- Create attached vehicles when needed
        local vehicles = GAME.GetVehicles()
        for i = 1, #vehicles do
            local vehicle = vehicles[i]

            if not TOW_TRUCK_MODELS[GetEntityModel(vehicle)] or not NetworkGetEntityIsNetworked(vehicle) or handledTowTrucks[NetworkGetNetworkIdFromEntity(vehicle)] then
                goto skip
            end

            local attachedVehicle = Entity(vehicle).state.towTruckAttachedVehicle
            if not attachedVehicle then
                goto skip
            end

            createAttachedVehicle(vehicle, attachedVehicle)

            ::skip::
        end

        -- Delete attached vehicles when tow truck get out of scope
        for towTruckNet, attachedVehicle in pairs(handledTowTrucks) do
            if NetworkDoesNetworkIdExist(towTruckNet) then
                goto continue
            end

            IO.Debug('Deleted tow truck attached vehicle', towTruckNet, attachedVehicle)
            GAME.DeleteEntity(attachedVehicle)
            handledTowTrucks[towTruckNet] = nil

            ::continue::
        end

        Wait(1000)
    end
end)

AddStateBagChangeHandler('towTruckAttachedVehicle', nil, function(bagName, key, value, reserved, replicated)
    local entity = GetEntityFromStateBagName(bagName)
    if entity == 0 then return end

    local entityNet = NetworkGetNetworkIdFromEntity(entity)

    -- Delete local attached vehicle if the server tell us to do so
    if value == nil then
        local attachedVehicle = handledTowTrucks[entityNet]
        if not attachedVehicle then
            return
        end

        GAME.DeleteEntity(attachedVehicle)
        handledTowTrucks[entityNet] = nil
        return
    end

    createAttachedVehicle(entity, value)
end)