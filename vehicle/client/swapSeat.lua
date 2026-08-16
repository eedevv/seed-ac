--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm('vehicle')

local uiVisible = false
local denySwapSeat = false

local function getPlayerSeatIndex(playerPed, vehicle)
    for i = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if GetPedInVehicleSeat(vehicle, i) == playerPed then
            return i
        end
    end

    return nil
end

local function swapSeat(seatIndex, requestSwap)
    local playerPed = CPlayer().Ped
    local vehicle = CPlayer().Vehicle

    local currentSeat = getPlayerSeatIndex(playerPed, vehicle)
    if currentSeat == seatIndex or CPlayer().Dead then
        return
    end

    if not requestSwap then
        CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, true)
        SetEntityVisible(playerPed, false, false)
        ClearPedTasks(playerPed, true)
        TaskLeaveVehicle(playerPed, vehicle, rageE.EVF.WARP_PED | rageE.EVF.DONT_WAIT_FOR_VEHICLE_TO_STOP)
    end

    local pedInSeat = GetPedInVehicleSeat(vehicle, seatIndex)
    if pedInSeat ~= 0 then
        if pedInSeat == playerPed then
            return
        end

        denySwapSeat = false

        if requestSwap then
            local targetPlayer = NetworkGetPlayerIndexFromPed(pedInSeat)
            local targetPlayerServerId = GetPlayerServerId(targetPlayer)

            m:EmitServerCb('requestSeatSwap', function(err)
                if err then
                    GAME.Notification(type(err) == "string" and err or "Le changement de place a échoué")
                    denySwapSeat = true
                end
            end, currentSeat, targetPlayerServerId, NetworkGetNetworkIdFromEntity(vehicle), seatIndex)
        end

        local expiryTime = GetGameTimer() + 10500
        local timedOut = false
        while not denySwapSeat do
            if GetPedInVehicleSeat(vehicle, seatIndex) == 0 then
                break
            end
            if expiryTime < GetGameTimer() then
                timedOut = true
                break
            end
            Wait(0)
        end

        if denySwapSeat then
            return
        end

        if timedOut then
            SetEntityVisible(playerPed, true, false)
            GAME.Notification("Le changement de place a échoué")

            Wait(0)
            CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, false)

            return
        end
    end

    SetEntityVisible(playerPed, true, false)
    SetPedIntoVehicle(playerPed, vehicle, seatIndex)

    TriggerEvent("ENDA.swapSeat", vehicle)

    Wait(0)
    CPlayer.SetFlag(E.PlayerFlags.SeatSwapInProgress, false)
end

function m.ToggleSwapSeatUI(state, numberOfSeats)
    if state == uiVisible then return end

    uiVisible = state
    if state then
        m.vehicleHudFrame:Focus(true, false)
    else
        m.vehicleHudFrame:Unfocus()
    end

    m.vehicleHudFrame:SendMessage({ action = 'swapSeat', state = state, numberOfSeats = numberOfSeats })
end

SEED.On('nui:ready', function()
    m.vehicleHudFrame:on('message', function(message, cb)
        local action = message.action

        if action == "selectSeat" then
            if not CPlayer.GetFlag(E.PlayerFlags.SeatSwapInProgress) then
                local seatIndex = tonumber(message.seat) - 2
                swapSeat(seatIndex, true)
                m.ToggleSwapSeatUI(false)
            else
                GAME.Notification("Vous êtes déjà en train de changer de place")
            end
        elseif action == "close" then
            m.ToggleSwapSeatUI(false)
        end

        cb({})
    end)
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    while CPlayer().Vehicle == vehicle do
        if CPlayer().Dead then
            goto continue
        end

        if IsControlPressed(0, 21 --[[ INPUT_SPRINT ]]) then
            DisableControlAction(0, 23, true)
            DisableControlAction(0, 75, true)

            if IsDisabledControlJustReleased(0, 23) or IsDisabledControlJustReleased(0, 75) then
                local numberOfSeats = GetVehicleMaxNumberOfPassengers(vehicle) + 1
                m.ToggleSwapSeatUI(not uiVisible, numberOfSeats)
            end
        end

        ::continue::
        Wait(0)
    end
end)

SEED.On('playerExitedVehicle', function()
    m.ToggleSwapSeatUI(false)
end)

m:OnNet('askForSwapSeat', function(seatIndex, name)
    GAME.ChoiceNotification("Voiture", "~y~Demande de changement de place", ('Voulez-vous échanger votre place avec %s ?'):format(name), nil, nil, function()
        if CPlayer().Dead then
            m:EmitServer('denySwapSeat')
            return
        end

        swapSeat(seatIndex, false)
        m:EmitServer('acceptSwapSeat')
    end, function()
        m:EmitServer('denySwapSeat')
    end)
end)

m:OnNet('rejectAskForSwapSeat', function()
    denySwapSeat = true
    GAME.Notification("Le changement de place a été refusé")
end)
