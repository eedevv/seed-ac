--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm('vehicle')
---@type CFGVehicle
local CFG = m:CFG()

---@type CInventory
local inventory = Modules.Get('inventory')

local qTarget = Modules.Get('qtarget')

local INVENTORY_TARGET_LABEL <const> = 'Ouvrir le coffre'

qTarget.AddVehicle({
    options = {
        {
            icon = 'fa-solid fa-vault',
            label = INVENTORY_TARGET_LABEL,
            event = m:EventFormatter('searchVehicleInv'),
            canInteract = function(entity)
                return CPlayer().OnFoot
            end
        }
    },
    distance = 2.5
})

function m.DoesVehicleHaveTrunk(vehicle)
    local vehicleHaveTrunk = GetIsDoorValid(vehicle, 5 --[[ VEH_EXT_BOOT ]])
    if not vehicleHaveTrunk then
        local vehicleModel = GetEntityModel(vehicle)
        vehicleHaveTrunk = CFG.NonPhysicalTrunkVehicles[vehicleModel]
            or IsThisModelABoat(vehicleModel)
            or IsThisModelAHeli(vehicleModel)
            or IsThisModelAPlane(vehicleModel)
            or IsThisModelATrain(vehicleModel)
    end

    return vehicleHaveTrunk
end

AddEventHandler(m:EventFormatter('searchVehicleInv'), function(eventData)
    local vehicle = eventData.entity

    if rageE.RandomPopulation[GetEntityPopulationType(vehicle)] then
        GAME.Notification('Le véhicule ne possède ~r~pas de coffre.')
        return
    end

    if not m.DoesVehicleHaveTrunk(vehicle) then
        GAME.Notification('Le véhicule ne possède ~r~pas de coffre.')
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

    m:TriggerServerCallback('subscribeToVehicleInv', function(err, inventoryId)
        if err then
            if type(err) == 'string' then
                GAME.Notification(err)
            end

            return
        end

        m:EmitSync('vehicleTrunkOpened')

        inventory.OpenInventory({
            target = {
                id = inventoryId,
                name = ('Coffre de véhicule [%s]'):format(GetVehicleNumberPlateText(vehicle))
            },
            hooks = {
                ['addTargetItem'] = function(data, cb)
                    m:EmitServer('putVehicleItem', NetworkGetNetworkIdFromEntity(vehicle), data.name, data.amount, data.uniqueId)
                    cb()
                end,
                ['removeTargetItem'] = function(data, cb)
                    m:EmitServer('getVehicleItem', NetworkGetNetworkIdFromEntity(vehicle), data.name, data.amount, data.uniqueId)
                    cb()
                end,
                ['closed'] = function()
                    m:EmitSync('vehicleTrunkClosed')
                    m:EmitServer('unsubscribeToVehicleInv', NetworkGetNetworkIdFromEntity(vehicle))
                end
            }
        })
    end, NetworkGetNetworkIdFromEntity(vehicle), GetVehicleClass(vehicle))
end)

local function startTrunkAnim(dict, anim, animTimeToWaitFor)
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local playerPed = CPlayer().Ped

    TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, 48)
    freeAnimDict()

    while GetEntityAnimCurrentTime(playerPed, dict, anim) < animTimeToWaitFor do
        if not IsEntityPlayingAnim(playerPed, dict, anim, 3) then
            return
        end

        Wait(0)
    end

    StopAnimTask(playerPed, dict, anim, 1.0)
end

local function startInTrunkAnim()
    local inTrunkDict <const> = 'amb@prop_human_bum_bin@base'
    local freeAnimDict = GAME.RequestAnimDict(inTrunkDict)

    TaskPlayAnim(CPlayer().Ped, inTrunkDict, 'base', 8.0, -8.0, -1, 1)
    freeAnimDict()
end

m:On('vehicleTrunkOpened', function()
    startTrunkAnim('rcmnigel3_trunk', 'out_trunk_trevor', 0.045)
    startInTrunkAnim()
end)

m:On('vehicleTrunkClosed', function()
    ClearPedTasks(CPlayer().Ped)
    startTrunkAnim('rcmepsilonism8', 'bag_handler_close_trunk_walk_left', 0.5)
end)