--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

---@class CVehicle : SHVehicle
local m = iAm('vehicle')
---@type CFGVehicle
local CFG = m:CFG()

local qTarget = Modules.Get('qtarget')

local DETECTION_DISTANCE <const> = 10.0

local SELL_TARGET_LABEL <const> = 'Céder'
local RESPAWN_TARGET_LABEL <const> = 'Respawn (En cas de bug)'

local ownedVehiclesWithTarget = {}
local ownedVehiclesBlips = {}

local function initOwnedVehiclesScan()
    local vehiclesStillValid = {}

    while true do
        Wait(1000)

        local vehicles = GAME.GetVehiclesInArea(CPlayer().Coords, DETECTION_DISTANCE)

        for i = 1, #vehicles do
            local vehicle = vehicles[i]

            if not NetworkGetEntityIsNetworked(vehicle) then
                goto continue
            end

            local vehicleState = Entity(vehicle).state

            local vehicleIdentifier = vehicleState.identifier
            if not vehicleIdentifier then
                goto continue
            end

            local vehicleSocietyId = vehicleState.societyId

            if not CPlayer.OwnsVehicle(vehicleIdentifier) and not CPlayer.IsCharacterInSociety(vehicleSocietyId) then
                goto continue
            end

            vehiclesStillValid[vehicle] = true

            if not ownedVehiclesWithTarget[vehicle] then
                local options = {}

                if not vehicleSocietyId then
                    options[#options + 1] = {
                        icon = 'fa-solid fa-hand-holding-hand',
                        label = SELL_TARGET_LABEL,
                        event = m:EventFormatter('sellVehicle'),
                        canInteract = function(entity)
                            return CPlayer().OnFoot
                        end
                    }
                end

                options[#options + 1] = {
                    icon = 'fa-solid fa-rotate-right',
                    label = RESPAWN_TARGET_LABEL,
                    event = m:EventFormatter('respawnVehicle'),
                    canInteract = function(entity)
                        return CPlayer().OnFoot
                    end
                }

                ownedVehiclesWithTarget[vehicle] = qTarget.AddTargetEntity(vehicle, { options = options, distance = 2.0 }, true)
            end

            ::continue::
        end

        for vehicle, targetCookies in pairs(ownedVehiclesWithTarget) do
            if not vehiclesStillValid[vehicle] then
                qTarget.RemoveTargetEntity(vehicle, targetCookies, true)
                ownedVehiclesWithTarget[vehicle] = nil
            end
        end

        table.wipe(vehiclesStillValid)
    end
end

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    initOwnedVehiclesScan()
end)

AddEventHandler(m:EventFormatter('respawnVehicle'), function(data)
    local vehicleEntity = data.entity
    if not AreAnyVehicleSeatsFree(vehicleEntity) then
        GAME.Notification('Ce véhicule est ~r~occupé~s~ par un joueur.')
        return
    end

    local vehicleState = Entity(vehicleEntity).state
    local vehicleIdentifier = vehicleState.identifier
    if not vehicleIdentifier then
        GAME.Notification('Ce véhicule ne vous appartient pas.')
        return
    end

    m:TriggerServerCallback('respawnPlayerVehicle', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(CFG.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('vehicle_successfully_respawned'))
    end, NetworkGetNetworkIdFromEntity(vehicleEntity), m.GetVehicleDamagesSyncedProps(vehicleEntity), IsVehicleOnAllWheels(vehicleEntity))
end)

local function ensureVehicleBlip(vehicleId, coords)
    while not CPlayer.GetCharacterIdentifier() do
        Wait(0)
    end

    local vehicle = CPlayer.GetCharacterOwnedVehicle(vehicleId)
    if not vehicle then
        return
    end

    local vehicleName = vehicle.name or SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or 'Inconnu'
    local previousBlip = ownedVehiclesBlips[vehicleId]

    if not previousBlip then
        local blip = GAME.RegisterBlip(coords)

        blip:SetName(('%s [%s]'):format(vehicleName, vehicle.props.plate))
        blip:SetSprite(326)
        blip:SetColour(28)
        blip:SetDisplay(3) -- Only show the blip on the main map
        blip:Init()

        ownedVehiclesBlips[vehicleId] = blip
    else
        previousBlip:SetCoords(coords)
    end
end

m:OnNet('ensureVehiclesBlips', function(data)
    for i = 1, #data do
        local vehicleData = data[i]
        local vehicleId, coords = vehicleData[1], vehicleData[2]

        ensureVehicleBlip(vehicleId, coords)
    end
end)

m:OnNet('ensureVehicleBlip', ensureVehicleBlip)

m:OnNet('removeVehicleBlip', function(vehicleId)
    local blip = ownedVehiclesBlips[vehicleId]
    if not blip then return end

    blip:Remove()
    ownedVehiclesBlips[vehicleId] = nil
end)