--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm("vehicle")
local CFG = m:CFG()

local FUEL_LEVEL_SYNC_DELAY <const> = 5000

function m.IsVehicleElectric(vehicle)
    return GetVehicleHasFlag(vehicle, 43)
end

function m.TickFuelLevel(vehicle, vehicleSpeed)
    if not GetIsVehicleEngineRunning(vehicle) then
        return
    end

    local vehState = Entity(vehicle).state
    local isHandlingFuel = vehState.isHandlingFuel
    local syncedFuelLevel = vehState.fuelLevel
    local fuelLevel = nil

    if not isHandlingFuel then
        if syncedFuelLevel then
            fuelLevel = syncedFuelLevel
            SetVehicleFuelLevel(vehicle, syncedFuelLevel)
        else
            fuelLevel = GetVehicleFuelLevel(vehicle)
        end

        vehState:set("isHandlingFuel", true, false)
    else
        fuelLevel = GetVehicleFuelLevel(vehicle)
    end

    local formattedVehSpeed = math.max(vehicleSpeed, 1.38) -- 5 km/h
    local fuelConsumption = formattedVehSpeed / 15000 -- approx. 1 hour at 100 km/h with a full tank of 65L to empty

    if vehState.spawnedRank then
        fuelConsumption = (fuelConsumption * (CFG.RanksFuelConsumptionMultipliers[vehState.spawnedRank] or 1.0))
    end

    fuelLevel = fuelLevel - fuelConsumption

    if fuelLevel < 0 then
        fuelLevel = 0
    end

    SetVehicleFuelLevel(vehicle, fuelLevel)

    if not syncedFuelLevel or math.abs(syncedFuelLevel - fuelLevel) > 0.2 then
        local lastFuelLevelSync = vehState.lastFuelLevelSync
        if not lastFuelLevelSync or lastFuelLevelSync + FUEL_LEVEL_SYNC_DELAY < GetGameTimer() then
            vehState:set("fuelLevel", fuelLevel, true)
            vehState:set("lastFuelLevelSync", GetGameTimer(), false)
        end
    end
end

function m.SetVehicleFuelLevel(vehicle, fuelLevel)
    local maxFuel = m.GetVehicleMaxFuelLevel(vehicle)
    if fuelLevel < 0 then
        fuelLevel = 0
    elseif fuelLevel > maxFuel then
        fuelLevel = maxFuel
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        SetVehicleFuelLevel(vehicle, fuelLevel)
        return
    end

    if not NetworkHasControlOfEntity(vehicle) then
        return
    end

    local vehState = Entity(vehicle).state
    vehState:set("fuelLevel", fuelLevel, true)
    vehState:set("lastFuelLevelSync", GetGameTimer(), false)
    SetVehicleFuelLevel(vehicle, fuelLevel)
end

SEED.On('game:props:setFuelLevel', m.SetVehicleFuelLevel)

--- @param vehicle number
--- @return number
function m.GetVehicleFuelLevel(vehicle)
    if CPlayer().Vehicle == vehicle and CPlayer().IsDriver then
        return GetVehicleFuelLevel(vehicle)
    end

    return Entity(vehicle).state.fuelLevel or GetVehicleFuelLevel(vehicle)
end

function m.GetVehicleMaxFuelLevel(vehicle)
    local vehicleFuelCapacity = GetVehicleHandlingFloat(vehicle, "CHandlingData", "fPetrolTankVolume")
    if vehicleFuelCapacity < 20.0 then
        return 20.0
    end

    return vehicleFuelCapacity
end