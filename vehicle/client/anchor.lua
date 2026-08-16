--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm("vehicle")

if not IS_GTA5 then return end

function m.PutAnchor(vehicle)
    local vehModel = GetEntityModel(vehicle)

    if not IsThisModelABoat(vehModel) and not IsThisModelAJetski(vehModel) then
        GAME.Notification('Vous devez être dans un bateau pour mettre l\'ancre.')
        return
    end

    local vehicleSpeed <const> = GetEntitySpeed(vehicle)

    if (vehicleSpeed * 3.6) > 20.0 then
        GAME.Notification('Vous devez être à l\'arrêt pour mettre l\'ancre.')
        return
    end

    if IsBoatAnchoredAndFrozen(vehicle) then
        SetBoatAnchor(vehicle, false)
        SetBoatFrozenWhenAnchored(vehicle, false)
        SetVehicleEngineOn(vehicle, true, true, false)
        GAME.Notification('Vous avez retiré l\'ancre.')
    else
        if not CanAnchorBoatHere(vehicle) then
            GAME.Notification('Vous ne pouvez pas mettre l\'ancre ici.')
            return
        end

        SetBoatAnchor(vehicle, true)
        SetVehicleEngineOn(vehicle, false, false, true)
        SetBoatFrozenWhenAnchored(vehicle, true)
        GAME.Notification('Vous avez mis l\'ancre.')
    end
end