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

---@type CAdmin
local adminMod = Modules.Get('admin')

---@type CQtarget
local qTarget = Modules.Get('qtarget')

local LOCK_TARGET_LABEL <const> = 'Déverrouiller/Verrouiller'

local RECEIVE_KEYS_LABEL <const> = 'Recevoir clés temporaires'
local VEHICLE_LOCK_COOLDOWN_MS <const> = 500
local vehicleLockLastKeyPress = 0

qTarget.AddVehicle({
    options = {
        {
            icon = 'fa-solid fa-key',
            label = LOCK_TARGET_LABEL,
            event = m:EventFormatter('useOwnedVehicleLock'),
            canInteract = function(entity)
                return CPlayer().OnFoot
            end
        },
        {
            icon = 'fa-solid fa-user-pen',
            label = 'Staff',
            canInteract = function(playerEntity)
                return CPlayer.HasPermission('access_admin_menu') and adminMod.IsInStaffMode()
            end,
            submenu = {
                {
                    icon = 'fa-solid fa-key',
                    label = RECEIVE_KEYS_LABEL,
                    event = m:EventFormatter('receiveVehicleKeys'),
                    canInteract = function(entity)
                        return CPlayer.HasPermission('access_admin_menu') and adminMod.IsInStaffMode()
                    end
                }
            }
        }
    },
    distance = 2.5
})

function m.StartLockAnim()
    local player = CPlayer()
    local playerPed = player.Ped

    local dict <const> = 'anim@mp_player_intmenu@key_fob@'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    local keyModel <const> = `lr_prop_carkey_fob`
    local freeModel = GAME.RequestModel(keyModel)

    local object = GAME.SpawnObject(keyModel, player.Coords)

    AttachEntityToEntity(object, playerPed, GetPedBoneIndex(playerPed, 0xDEAD), 0.12, 0.04, -0.025, -100.0, 100.0, 0.0, true, true, false, true, 1, true)
    TaskPlayAnim(playerPed, dict, 'fob_click_fp', 8.0, 8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)

    freeAnimDict()
    freeModel()

    SEED.Thread(function()
        while GetEntityAnimCurrentTime(playerPed, dict, 'fob_click_fp') <= 0.7 do
            Wait(0)
        end

        GAME.DeleteEntity(object)
    end)
end

GAME.RegisterControl('vehicle_lock', 'Déverrouiller/Verrouiller un véhicule', { 'keyboard', 'u' }, nil, function()
    if CPlayer().Dead then return end

    -- Get vehicle entity
    local player = CPlayer()
    local playerVehicle = player.Vehicle
    local targetVehicle

    if playerVehicle ~= 0 then
        targetVehicle = playerVehicle
    else
        local vehicle, distance = GAME.GetClosestVehicle(player.Coords)
        if vehicle == -1 or distance > 3.0 then return end
        targetVehicle = vehicle
    end

    TriggerEvent(m:EventFormatter('useOwnedVehicleLock'), { entity = targetVehicle })
end)

AddEventHandler(m:EventFormatter('useOwnedVehicleLock'), function(data)
    local vehicle = data.entity

    if vehicleLockLastKeyPress + VEHICLE_LOCK_COOLDOWN_MS > GetGameTimer() then
        GAME.Notification('Veuillez patienter pour effectuer cet action.')
        return
    end

    vehicleLockLastKeyPress = GetGameTimer()

    local handled = false

    m:EmitSync('hook:useOwnedVehicleLock', vehicle, function()
        handled = true
    end)

    if handled then
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        GAME.Notification("Vous n'avez pas la clé de ce véhicule.")
        return
    end

    m:TriggerServerCallback('toggleVehicleLock', function(success, message)
        if message then GAME.Notification(message) end
        if not success then return end

        if not CPlayer().InVehicle then
            m.StartLockAnim()
        end

        PlaySoundFromEntity(-1, 'Remote_Control_Fob', data.entity, 'PI_Menu_Sounds', true, 0)
    end, NetworkGetNetworkIdFromEntity(vehicle))
end)

AddEventHandler(m:EventFormatter('receiveVehicleKeys'), function(data)
    m:TriggerServerCallback('receiveVehicleKeys', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(CFG.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('received_temporary_vehicle_keys'))
    end, NetworkGetNetworkIdFromEntity(data.entity))
end)
