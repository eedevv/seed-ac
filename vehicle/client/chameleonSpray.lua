--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm('vehicle')

if not IS_GTA5 then
    return
end

---@type CAudio
local audio = Modules.Get('audio')

m:OnNet('chameleonSprayUse', function(uniqueId)
    if not CPlayer().OnFoot then
        GAME.Notification('Vous devez être à terre et hors d\'un véhicule')
        return
    end

    local vehicle = GAME.GetVehicleInFront(CPlayer().Ped)
    if vehicle <= 0 then
        GAME.Notification(i18nU('no_vehicles_in_front'))
        return
    end

    local vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)

    m:TriggerServerCallback('chameleonSprayUsing', function(errCode)
        if errCode then
            if errCode == 0x1 then
                GAME.Notification(i18nU('chameleon_spray_not_owner'))
            elseif errCode == 0x2 then
                GAME.Notification(i18nU('chameleon_spray_not_in_inventory'))
            elseif errCode == 0x3 then
                GAME.Notification(i18nU('chameleon_spray_already_using'))
            end

            return
        end

        local animDict, animName = 'anim@amb@business@weed@weed_inspecting_lo_med_hi@', 'weed_spraybottle_stand_spraying_01_inspector'
        local freeDict = GAME.RequestAnimDict(animDict)
        TaskPlayAnim(CPlayer().Ped, animDict, animName, 1.0, 1.0, -1, 16, 0.0, false, false, false)
        freeDict()

        Wait(13000)

        StopAnimTask(CPlayer().Ped, animDict, animName, -4.0)
        m:EmitServer('chameleonSprayUsed', uniqueId, vehicleNetId)
    end, uniqueId, vehicleNetId)
end)

local SpraySoundIID = IID.NewFactory(1, 10)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `chameleon_spray` then return end

    local soundCoords = GetEntityCoords(netAttachedEntity.handle)
    local soundId = ('chameleon_spray:%u'):format(SpraySoundIID:NextId())
    audio.CPlayUrlPos(soundId, ('%s/sounds/spray.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.2, soundCoords, false, nil, 8.0)
    audio.Distance(soundId, 3.0)
end)