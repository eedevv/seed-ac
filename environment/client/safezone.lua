--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironment
local m = iAm("environment")

m.safeZones = nil

local DISABLED_SAFEZONES_CONTROLS = nil

if IS_GTA5 then
    DISABLED_SAFEZONES_CONTROLS = {
        { group = 0, control = 24, message = "~r~Vous ne pouvez pas faire ceci en SafeZone", condition = function()
            return CPlayer().Weapon == `weapon_unarmed`
        end },
        { group = 0, control = 69, message = "~r~Vous ne pouvez pas faire ceci en SafeZone", condition = function()
            return CPlayer().InVehicle
        end },
        { group = 0, control = 92, message = "~r~Vous ne pouvez pas faire ceci en SafeZone", condition = function()
            return CPlayer().InVehicle
        end }
    }
else
    DISABLED_SAFEZONES_CONTROLS = {}
end

local authorizedWeapons <const> = {
    [`weapon_object`] = true,
    [`object`] = true,
    [`weapon_unarmed`] = true,
    [`weapon_snowball`] = true
}

m.inSafeZone = false
local closestZoneIdx = -1

m:On('enteredSafezone', function(zoneCoords)
    GAME.Notification('~g~Vous êtes en SafeZone')

    m:ThreadNow(function()
        while m.inSafeZone do
            do
                local Player = CPlayer()

                DisablePlayerFiring(Player.ID, true)
                NetworkSetFriendlyFireOption(false)

                if not authorizedWeapons[CPlayer().Weapon] then
                    SetCurrentPedWeapon(CPlayer().Ped, `weapon_unarmed`, true)
                end
            end

            for i = 1, #DISABLED_SAFEZONES_CONTROLS do
                local disabledControl = DISABLED_SAFEZONES_CONTROLS[i]

                if (not disabledControl.condition or disabledControl.condition()) and IsControlEnabled(disabledControl.group, disabledControl.control) then -- don't notify if another script is taking care of this control
                    DisableControlAction(disabledControl.group, disabledControl.control, true)

                    if IsDisabledControlJustPressed(disabledControl.group, disabledControl.control) then
                        if disabledControl.message then
                            GAME.Notification(disabledControl.message)
                        end
                    end
                end
            end

            :: continue ::
            Wait(0)
        end
    end)
end)

m:On('exitedSafezone', function()
    NetworkSetFriendlyFireOption(true)
    GAME.Notification('~r~Vous n\'êtes plus en SafeZone')
end)

local function refreshClosestZone()
    local plyCoords = CPlayer().Coords
    local minDistance = 10000.0

    local newClosestZoneIdx = -1

    for i = 1, #m.safeZones do
        local safeZone = m.safeZones[i]

        if safeZone.active then
            local dist = #(safeZone.coords - plyCoords)

            if dist < minDistance then
                minDistance = dist
                newClosestZoneIdx = i
            end
        end
    end

    closestZoneIdx = newClosestZoneIdx
end

local function initSafezoneThreads()
    while not m.safeZones do
        Wait(0)
    end

    m:Thread(function()
        while true do
            refreshClosestZone()
            Wait(1000)
        end
    end)

    m:Thread(function()
        while true do
            if closestZoneIdx ~= -1 then
                local safeZone <const> = m.safeZones[closestZoneIdx]

                if not safeZone or #(safeZone.coords - CPlayer().Coords) > safeZone.range or not safeZone.active then
                    if m.inSafeZone then
                        m.inSafeZone = false
                        m:Emit('exitedSafezone')
                    end
                else
                    if not m.inSafeZone then
                        m.inSafeZone = true
                        m:Emit('enteredSafezone', safeZone.coords)
                    end
                end
            else
                if m.inSafeZone then
                    m.inSafeZone = false
                    m:Emit('exitedSafezone')
                end
            end

            Wait(100)
        end
    end)
end

function m.IsInSafezone()
    return m.inSafeZone
end

function m.AuthorizeWeaponInSafezone(weaponHash)
    authorizedWeapons[weaponHash] = true
end

m:OnNet('cache:safezone:init', function(safeZones)
    m.safeZones = safeZones
    refreshClosestZone()
end)

m:OnNet('cache:safezone:add', function(safeZone)
    m.safeZones[#m.safeZones + 1] = safeZone
    refreshClosestZone()
end)

m:OnNet('cache:safezone:remove', function(safeZoneId)
    for i = #m.safeZones, 1, -1 do
        local safeZone = m.safeZones[i]

        if safeZone.id == safeZoneId then
            table.remove(m.safeZones, i)
            break
        end
    end

    refreshClosestZone()
end)

m:OnNet('cache:safezone:update', function(updatedSafeZone)
    for i = #m.safeZones, 1, -1 do
        local safeZone = m.safeZones[i]

        if safeZone.id == updatedSafeZone.id then
            m.safeZones[i] = updatedSafeZone
            break
        end
    end

    refreshClosestZone()
end)

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then return end
    SEED.RemoveListener('playerSpawned', onPlayerSpawned)
    initSafezoneThreads()
end

SEED.On('playerSpawned', onPlayerSpawned)
