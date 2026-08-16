--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironment
local m = iAm("environment")
local CFG = m:CFG()

---@type CZones
local zones = Modules.Get("zones")

---@type xMenu
local elevatorMenu = nil

local ENTER_EXIT_LABELS = { 'Entrer', 'Sortir' }

local function openElevatorMenu(elevatorPointId, elevatorFloorIdx, elevatorFloors)
    elevatorMenu:Reset()

    for i = 1, #elevatorFloors do
        local elevatorFloor = elevatorFloors[i]
        local elevatorFloorPos = elevatorFloor.coords
        if i == elevatorFloorIdx then
            goto continue
        end

        local buttonLabel = i == 1 and "Rez de chaussée" or ("Etage %d"):format(i - 1)
        buttonLabel = elevatorFloor.label or buttonLabel

        elevatorMenu:AddButton(buttonLabel)
                    :on("buttonPress", function()
            local p = promise.new()
            m:TriggerServerCallback("teleportElevator", function(err)
                p:resolve(err)
            end, elevatorPointId, elevatorFloorIdx, i)

            local err = Citizen.Await(p)
            if err then
                local errorLabel = CFG.Errors[err]

                if errorLabel then
                    GAME.Notification(errorLabel)
                end

                return
            end

            elevatorMenu:Show(false)
            DoScreenFadeOut(400)
            Wait(400)

            GAME.Teleport(CPlayer().Ped, elevatorFloorPos, { noOffset = true })

            DoScreenFadeIn(600)
            Wait(600)
        end)

        :: continue ::
    end

    elevatorMenu:Show(true)
end

local function initElevatorZone(pointData)
    local elevatorFloors = pointData.data
    local addedZones = {}

    for i = 1, #elevatorFloors do
        local elevatorFloor = elevatorFloors[i]

        local zone = zones.AddZone(elevatorFloor.coords, 1, {
            helpPrompt = { text = 'Utiliser l\'ascenseur', control = 51, coords = elevatorFloor.coords, hint = false }
        })

        zone:on('promptControlReleased', function()
            openElevatorMenu(pointData.id, i, elevatorFloors)
        end)

        zone:on('exited', function()
            if elevatorMenu:IsVisible() then
                elevatorMenu:Show(false)
            end
        end)

        addedZones[#addedZones + 1] = zone
    end

    return addedZones
end

local function initTeleportZone(pointData)
    local teleportPoint = pointData.data
    local addedZones = {}

    for i = 1, #ENTER_EXIT_LABELS do
        if teleportPoint[4] and i ~= teleportPoint[4] then -- onewayIdx
            goto continue
        end

        local zone = zones.AddZone(teleportPoint[i].xyz, 1.5, {
            helpPrompt = { text = ENTER_EXIT_LABELS[i], control = 51, coords = teleportPoint[i].xyz, hint = true }
        })

        zone:on('promptControlReleased', function()
            local destinationPointIdx = i == 1 and 2 or 1
            local destinationPoint = teleportPoint[destinationPointIdx]

            local vehPassengers = {}

            if CPlayer().InVehicle and CPlayer().IsDriver then
                local playerVeh = CPlayer().Vehicle

                if GetVehicleNumberOfPassengers(playerVeh) > 0 then
                    for j = 0, GetVehicleMaxNumberOfPassengers(playerVeh) do
                        local passengerPed = GetPedInVehicleSeat(playerVeh, j)

                        if passengerPed > 0 and IsPedAPlayer(passengerPed) then
                            local passengerId = NetworkGetPlayerIndexFromPed(passengerPed)
                            local passengerServerId = GetPlayerServerId(passengerId)

                            vehPassengers[#vehPassengers + 1] = passengerServerId
                        end
                    end
                end
            end

            local p = promise.new()
            m:TriggerServerCallback("teleport", function(err)
                p:resolve(err)
            end, pointData.id, i, destinationPointIdx, vehPassengers)

            local err = Citizen.Await(p)
            if err then
                local errorLabel = CFG.Errors[err]

                if errorLabel then
                    GAME.Notification(errorLabel)
                end

                return
            end

            DoScreenFadeOut(400)
            Wait(400)

            GAME.Teleport(CPlayer().Ped, destinationPoint.xyz, {
                noOffset = true,
                withVehicle = teleportPoint[3],
                heading = destinationPoint.w or nil
            })

            DoScreenFadeIn(600)
        end)

        addedZones[#addedZones + 1] = zone

        :: continue ::
    end

    return addedZones
end

function m.RemoveZones(zonesList)
    for i = 1, #zonesList do
        local zone = zonesList[i]
        if zone then
            zone:Remove()
        end
    end
end

m:OnNet('createdTeleportPoint', m.LoadPoint)
m:OnNet('removedTeleportPoint', m.UnloadPoint)
m:OnNet('initSavedTeleportPoints', m.LoadPoints)
m:OnNet('updatedTeleportPoint', function(pointType, createdPoint)
    m.UnloadPoint(pointType, createdPoint.id)
    m.LoadPoint(pointType, createdPoint)
end)

m:OnStart(function()
    elevatorMenu = SEED.Classes.xMenu('elevator_menu', 'Ascenceur', 'Etages')
end)

m.InitTeleportZone = initTeleportZone
m.InitElevatorZone = initElevatorZone
