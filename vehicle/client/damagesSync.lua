--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

function m.GetVehicleDamagesSyncedProps(vehicle)
    local properties = GAME.GetEntityProperties(vehicle)

    return {
        windowsIntact = properties.windowsIntact,
        tyresBurst = properties.tyresBurst,
        deformation = GAME.GetVehicleDeformation(vehicle)
    }
end

function m.SyncVehicleDamages(vehicle)
    m:EmitServer('syncVehicleDamages', NetworkGetNetworkIdFromEntity(vehicle), m.GetVehicleDamagesSyncedProps(vehicle))
end

function m.SyncVehiclesDamages(vehiclesDamages)
    m:EmitServer('syncVehiclesDamages', vehiclesDamages)
end