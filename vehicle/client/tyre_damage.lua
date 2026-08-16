--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle
local m = iAm('vehicle')
local CFG = m:CFG()

---@enum VehicleWheel
local eVehicleWheels = {
	WHEEL_LF = 0, -- Vehicle Left front
	WHEEL_RF = 1, -- Vehicle Right front
	WHEEL_LM = 2, -- Vehicle Left middle
	WHEEL_RM = 3, -- Vehicle Right middle
	WHEEL_LR = 4, -- Vehicle Left rear
	WHEEL_RR = 5, -- Vehicle Right rear
	WHEEL_BF = 6, -- Bike front
	WHEEL_BR = 7, -- Bike rear
	MAX_WHEELS = 8
}

local defaultAcceleration = 0.0

local function getVehicleBrokenWheels(vehicle)
    local isBike = GetVehicleClass(vehicle) == 8
    local brokenWheels = 0
    for i = isBike and eVehicleWheels.WHEEL_BF or eVehicleWheels.WHEEL_LF, eVehicleWheels.MAX_WHEELS - (isBike and 1 or 3) do
        if IsVehicleTyreBurst(vehicle, i, false) then
            brokenWheels = brokenWheels + 1
        end
    end

    return brokenWheels
end

local function getVehicleVelocityLoss(vehicle)
    local numOfWheels = math.max(GetVehicleNumberOfWheels(vehicle), 1)
    local brokenWheels = getVehicleBrokenWheels(vehicle)
    return (brokenWheels / numOfWheels) * CFG.TyreDamageVelocityLossMultiplier
end

local function computeAccelerationPenalty(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then
        return
    end

    local velocityLoss = getVehicleVelocityLoss(vehicle)
    local newAcceleration = math.max(defaultAcceleration * (1.0 - velocityLoss), 0.025)
    SetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveForce", newAcceleration)
end

SEED.On('vehicleTookDamage', function(data)
    if not data or not data.vehicle or not DoesEntityExist(data.vehicle) then
        return
    end

    computeAccelerationPenalty(data.vehicle)
end)

SEED.On('playerEnteredVehicle', function(vehicle)
   if not DoesEntityExist(vehicle) then
       return
   end

   defaultAcceleration = GetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveForce")
   computeAccelerationPenalty(vehicle)
end)

SEED.On('playerExitedVehicle', function(vehicle)
   if not DoesEntityExist(vehicle) then
        return
   end

   SetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveForce", defaultAcceleration)
end)

SEED.On('game:props:vehicleRepaired', function(vehicle)
    if not DoesEntityExist(vehicle) then
        return
    end

    SetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveForce", defaultAcceleration)
    computeAccelerationPenalty(vehicle)
end)
