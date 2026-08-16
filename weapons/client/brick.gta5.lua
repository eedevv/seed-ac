--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CWeapons : SHWeapons
local m = iAm('weapons')
local CFG = m:CFG()

---@type CQtarget
local qtarget = Modules.Get('qtarget')

---@type CEntityStreamer
local entityStreamer = Modules.Get('entity-streamer')

---@type CRageMenu
local rageMenu = Modules.Get('rage-menu')

local isBrickThreadRunning = false

local bricksInfos = {
    { hash = `WEAPON_BRICK`, instrText = i18nU("melee_mode") },
    { hash = `WEAPON_BRICK_MELEE`, instrText = i18nU("distance_mode") }
}

local function startBrickThread(playerPed)
    if isBrickThreadRunning then
        return
    end

    isBrickThreadRunning = true

    ---@type InstructionalButtonUI
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18nU("melee_mode"), 46)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    m:Thread(function()
        local lastSwitchTime = GetGameTimer()

        while CPlayer().Weapon == `WEAPON_BRICK` or CPlayer().Weapon == `WEAPON_BRICK_MELEE` do
            DisableControlAction(0, 46, true) -- E

            if IsDisabledControlJustPressed(0, 46) and GetGameTimer() - lastSwitchTime > 500 then
                local brickInfo = CPlayer().Weapon == `WEAPON_BRICK` and bricksInfos[2] or bricksInfos[1]
                instructionalButtonsMgr.items[1].name = brickInfo.instrText
                instructionalButtonsMgr:Refresh()

                RemoveAllPedWeapons(playerPed)
                GiveWeaponToPed(playerPed, brickInfo.hash, 1, false, false)
                SetCurrentPedWeapon(playerPed, brickInfo.hash, true)
                lastSwitchTime = GetGameTimer()
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
        isBrickThreadRunning = false
    end)
end

AddEventHandler(m:EventFormatter("takeBrick"), function(data)
    m:EmitServerCb("tryToTakeBrick", function(err)
        if err then
            local errorLabel = CFG.Errors[err]
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        local playerPed = CPlayer().Ped

        local dict <const> = 'random@domestic'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'pickup_low', 8.0, -8.0, -1, 48)
        freeAnimDict()
        Wait(1000)

        GiveWeaponToPed(playerPed, `WEAPON_BRICK`, 1, false, false)
        SetCurrentPedWeapon(playerPed, `WEAPON_BRICK`, true)

        startBrickThread(playerPed)
    end)
end)

m:OnStart(function()
    local registeredTargetModels = {}

    for i = 1, #CFG.BrickZones do
        local brickZone <const> = CFG.BrickZones[i]

        local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, brickZone.model, brickZone.coords.xyz)

        streamableEntity:on('streamedIn', function(object)
            SetEntityHeading(object, (brickZone.coords.w or 0.0) - 180.0)
            PlaceObjectOnGroundProperly(object, false)
            FreezeEntityPosition(object, true)
        end)

        if not registeredTargetModels[brickZone.model] then
            qtarget.AddTargetModel(brickZone.model, {
                options = {
                    { icon = "fa-solid fa-block-brick", label = "Prendre une brique", event = m:EventFormatter("takeBrick") },
                },
                distance = 2.0
            })

            registeredTargetModels[brickZone.model] = true
        end
    end
end)