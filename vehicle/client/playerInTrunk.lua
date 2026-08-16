--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then return end

---@class CVehicle : SHVehicle
local m = iAm('vehicle')
---@type CFGVehicle
local CFG = m:CFG()

---@type CQtarget
local qTarget = Modules.Get('qtarget')

local ENTER_TRUNK_TARGET_LABEL <const> = 'Rentrer dans le coffre'

local inVehicleTrunk = nil

qTarget.AddVehicle({
    options = {
        { icon = 'fa-solid fa-truck-ramp', label = ENTER_TRUNK_TARGET_LABEL, event = m:EventFormatter('enterIntoVehicleTrunk'), canInteract = function()
            return CPlayer().OnFoot and not inVehicleTrunk
        end }
    },
    distance = 2.5
})

local function exitTrunk()
    local playerPed = CPlayer().Ped

    m:EmitServer('exitTrunk')
    SetEntityCollision(playerPed, true, true)

    while DoesEntityExist(inVehicleTrunk) and GetVehicleDoorAngleRatio(inVehicleTrunk, 5) <= 0.0 do
        Wait(0)
    end

    Wait(750)

    DetachEntity(playerPed, true, true)
    SetEntityVisible(playerPed, true, false)
    ClearPedTasks(playerPed)
    local coords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, -0.5, -0.75)
    SetEntityCoords(playerPed, coords.x, coords.y, coords.z)
    Wait(250)

    inVehicleTrunk = nil
    qTarget.PauseTarget(false)
    m:EmitServer('exitedTrunk')
    GAME.Notification('Vous êtes sorti ~g~du coffre.')
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
end

local function updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)
    local trunkBoneIndex = GetEntityBoneIndexByName(vehicle, 'boot')
    local trunkBoneCoords = GetWorldPositionOfEntityBone(vehicle, trunkBoneIndex)

    local camCoords = trunkBoneCoords + trunkCameraOffset
    SetCamCoord(trunkCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(trunkCamera, trunkBoneCoords.x, trunkBoneCoords.y, trunkBoneCoords.z)
end

local function enterTrunk(vehicle)
    qTarget.PauseTarget(true)
    local vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)

    m:TriggerServerCallback('enterInTrunk', function(err)
        if err then
            if err == 0x2 or err == 0x3 then
                GAME.Notification('~r~Action impossible~s~ : Vous ne pouvez pas rentrer ~r~dans ce coffre.')
            end

            qTarget.PauseTarget(false)
            return
        end

        local playerPed = CPlayer().Ped
        local dict = 'timetable@floyd@cryingonbed@base'

        while GetVehicleDoorAngleRatio(vehicle, 5) <= 0.0 do
            Wait(0)
        end

        AttachEntityToEntity(playerPed, vehicle, -1, 0.0, -2.2, 0.5, 0.0, 0.0, 0.0, false, false, false, false, 20, true)
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'base', 8.0, -8.0, -1, 1, 0.0, false, false, false)
        freeAnimDict()
        Wait(1500)

        SetEntityCollision(playerPed, false, false)

        local trunkCamera = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        local trunkCameraOffset = vec3(0.0, -3.0, 1.0)

        AttachCamToEntity(trunkCamera, vehicle, trunkCameraOffset.x, trunkCameraOffset.y, trunkCameraOffset.z, true)
        updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)

        SetCamActive(trunkCamera, true)
        RenderScriptCams(true, false, 0, true, false)

        inVehicleTrunk = vehicle
        m:EmitServer('enteredTrunk')
        GAME.Notification('Vous êtes rentré ~g~dans le coffre.')

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        m:Thread(function()
            while inVehicleTrunk do
                Wait(0)

                if GetRenderingCam() ~= trunkCamera and not IsGameplayCamRendering() then
                    SetCamActive(m.trunkCamera, true)
                    RenderScriptCams(true, false, 0, true, false)
                end

                DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 125)
                GAME.HelpText("~INPUT_CONTEXT~ pour sortir du coffre.")

                if not DoesEntityExist(vehicle) or IsControlJustPressed(0, 51) then
                    GAME.DestroyCam(trunkCamera)
                    RenderScriptCams(false, false, 0, true, false)
                    exitTrunk()
                    break
                end

                updateCamToFollowVehicle(vehicle, trunkCamera, trunkCameraOffset)

                if GetVehicleDoorAngleRatio(vehicle, 5) < 0.9 then
                    SetEntityVisible(playerPed, false, false)
                else
                    if not IsEntityPlayingAnim(playerPed, dict, 3) then
                        TaskPlayAnim(playerPed, dict, 'base', 8.0, -8.0, -1, 1, 0.0, false, false, false)
                        SetEntityVisible(playerPed, true, false)
                    end
                end
            end
        end)
    end, vehicleNetId)
end

AddEventHandler(m:EventFormatter('enterIntoVehicleTrunk'), function(data)
    local vehicle = data.entity

    local vehicleHaveTrunk = GetIsDoorValid(vehicle, 5 --[[ VEH_EXT_BOOT ]])
    if not vehicleHaveTrunk then
        GAME.Notification('Le véhicule ne possède ~r~pas de coffre.')
        return
    end

    if IsVehicleDoorDamaged(vehicle, 5 --[[ VEH_EXT_BOOT ]]) then
        GAME.Notification('Le coffre du véhicule est ~r~trop endommagé.')
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification('Le coffre du véhicule est ~r~verrouillé.')
        return
    end

    local lockStatus = GetVehicleDoorLockStatus(vehicle)
    if lockStatus ~= 0 and lockStatus ~= 1 and lockStatus ~= 5 then
        GAME.Notification('Le coffre du véhicule est ~r~verrouillé.')
        return
    end

    local playerPed = CPlayer().Ped
    if GAME.IsClosestPlayerPedAttachedToPed(playerPed) or GAME.IsPedAttachedToAnyPlayerPed(playerPed) then
        GAME.Notification("~r~Action impossible~s~ : Vous ne pouvez pas rentrer dans un coffre en étant attaché à quelqu'un.")
        return
    end

    enterTrunk(vehicle)
end)
