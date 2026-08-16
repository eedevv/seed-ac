--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle
local m = iAm("vehicle")
local CFG = m:CFG()

---@type CPersonalMenu
local personalMenu = Modules.Get("personalmenu")
---@type CQtarget
local qTarget = Modules.Get("qtarget")
---@type CAdmin
local adminMod = Modules.Get("admin")

if not IS_GTA5 then
    return
end

---@class CDjGta5 : SHDjGta5
local djMod = Modules.Get('dj-gta5')

local VEHICLE_TYPE_PLANE <const> = 1
local VEHICLE_TYPE_HELICOPTER <const> = 8

local LAST_VEHICLES_REQUEST_COOLDOWN <const> = 10 * 1000
local lastVehiclesRequest = 0
local cachedVehicles = nil

local engineSmokeThreshold = 1000.0 - CFG.RealVehicleHealth * (1.0 - CFG.EngineSmokePercent)

local makeVehicleOnButtonPressFunction = function(cb)
    return function()
        if not CPlayer().InVehicle then
            GAME.Notification(i18n('not_in_vehicle'))
            return
        end

        if not CPlayer().IsDriver then
            GAME.Notification(i18n('not_vehicle_driver'))
            return
        end

        cb()
    end
end

local cruiseControlSpeedsKmh = { 30, 50, 70, 90, 110, 130, 170, 200 }
local shouldResetCruiseControl = false

local doorListIndex = 1

function m.ToggleVehicleDoorPhysically(vehicle, doorIdx)
    local doorState = GetVehicleDoorAngleRatio(vehicle, doorIdx)

    if doorState > 0.0 then
        SetVehicleDoorShut(vehicle, doorIdx, false)
    else
        SetVehicleDoorOpen(vehicle, doorIdx, false, false)
    end
end

SEED.On('playerExitedVehicle', function(vehicleExited)
    if not shouldResetCruiseControl then return end
    if not DoesEntityExist(vehicleExited) then return end

    SetVehicleMaxSpeed(vehicleExited, GetVehicleHandlingFloat(vehicleExited, "CHandlingData", "fInitialDriveMaxFlatVel"))
    shouldResetCruiseControl = false
end)

function m.AddVehicleMenu(pm)
    local vehicleMenu = SEED.Classes.xMenu('vehicle_menu', i18n('vehicle_management'), i18n('actions_list'))
    pm:AddSubmenu(vehicleMenu):SetIcon('fa-regular fa-car')

    local vehicleCruiseControlMenu = SEED.Classes.xMenu('vehicle_cruise_control_menu', i18n('cruise_control'), i18n('speeds_list'))
    vehicleMenu:AddSubmenu(vehicleCruiseControlMenu)

    vehicleCruiseControlMenu:AddButton(i18n('deactivate')):on('buttonPress', makeVehicleOnButtonPressFunction(function()
        local vehicle = CPlayer().Vehicle
        SetVehicleMaxSpeed(vehicle, GetVehicleHandlingFloat(vehicle, "CHandlingData", "fInitialDriveMaxFlatVel"))
        shouldResetCruiseControl = false
        GAME.Notification(i18n('cruise_control_deactivated'))
    end))

    for i = 1, #cruiseControlSpeedsKmh do
        local speedKmh = cruiseControlSpeedsKmh[i]
        vehicleCruiseControlMenu:AddButton(i18n('activate_cruise_speed', speedKmh)):on('buttonPress', makeVehicleOnButtonPressFunction(function()
            local vehicle = CPlayer().Vehicle
            local vehicleSpeed = GetEntitySpeed(vehicle) -- meters per second
            local newSpeed = speedKmh / 3.6

            if vehicleSpeed > newSpeed then
                GAME.Notification(i18n('in_order_to_activate_cruise_control', speedKmh))
                return
            end

            SetVehicleMaxSpeed(vehicle, newSpeed)
            shouldResetCruiseControl = true
            GAME.Notification(i18n('cruise_control_activated', speedKmh))
        end))
    end

    vehicleMenu:AddButton(i18n('vehicle_engine_button')):on('buttonPress', makeVehicleOnButtonPressFunction(function()
        local vehicle = CPlayer().Vehicle

        if Entity(vehicle).state['refueling'] then
            GAME.Notification(i18n('cannot_change_engine_while_refueling'))
            return
        end

        SetVehicleEngineOn(vehicle, not GetIsVehicleEngineRunning(vehicle), false, true)
    end))

    if djMod then
        vehicleMenu:AddButton('Radio'):on('buttonPress', function()
            if not CPlayer().InVehicle then
                GAME.Notification(i18n('not_in_vehicle'))
                return
            end

            if not DEV and not CPlayer.IsRank('mvp') then
                GAME.Notification('Vous devez être MVP minimum pour accéder à la radio !')
                return
            end

            djMod.OpenVehicleRadioMenu(vehicleMenu, NetworkGetNetworkIdFromEntity(CPlayer().Vehicle))
        end)
    end

    local doorsList = {
        i18n('vehicle_door_frontleft'),
        i18n('vehicle_door_frontright'),
        i18n('vehicle_door_rearleft'),
        i18n('vehicle_door_rearright')
    }

    local openCloseDoorBtn = vehicleMenu:AddList(i18n('vehicle_door_button'), doorsList)
    openCloseDoorBtn:on('listChange', function(listIndex, listText)
        doorListIndex = listIndex
    end)

    openCloseDoorBtn:on('buttonPress', makeVehicleOnButtonPressFunction(function()
        m.ToggleVehicleDoorPhysically(CPlayer().Vehicle, doorListIndex - 1)
    end))

    vehicleMenu:AddButton(i18n('vehicle_bonnet_button')):on('buttonPress', makeVehicleOnButtonPressFunction(function()
        m.ToggleVehicleDoorPhysically(CPlayer().Vehicle, 4)
    end))

    vehicleMenu:AddButton(i18n('vehicle_boot_button')):on('buttonPress', makeVehicleOnButtonPressFunction(function()
        m.ToggleVehicleDoorPhysically(CPlayer().Vehicle, 5)
    end))

    vehicleMenu:AddButton(i18n('put_anchor')):on('buttonPress', makeVehicleOnButtonPressFunction(function()
        m.PutAnchor(CPlayer().Vehicle)
    end))
end

---@type Frame
local vehicleHudFrame = nil

SEED.On('nui:ready', function()
    vehicleHudFrame = SEED.AddFrame('vehicle-hud', ('%s/%s/index.html'):format(m:GetCfxNuiPath(), SEED.GetTheme().hud == 'fratworld' and 'ui-fratworld' or 'ui'), true)
    m.vehicleHudFrame = vehicleHudFrame
end)

local vehicleHudVisible = false
local vehicleHudUiMessage = {}
local lastVehicleHudUiMessageAt = 0

local FUEL_TICK_DELAY = 100
local lastFuelTick = 0

local disabledRagdoll = false

local function hideVehicleHud()
    if not vehicleHudVisible then return end

    lastVehicleHudUiMessageAt = 0
    vehicleHudVisible = false
    vehicleHudUiMessage.showHud = false

    vehicleHudFrame:SendMessage(vehicleHudUiMessage)
    table.wipe(vehicleHudUiMessage)
end

local function inVehicleDriverTick(vehicle)
    local timeNow = GetGameTimer()

    local vehModel = GetEntityModel(vehicle)
    local vehSpeed = GetEntitySpeed(vehicle)
    local vehSpeedKmh = math.ceil(vehSpeed * 3.6)

    local isABike = IsThisModelABike(vehModel)

    if IsThisModelACar(vehModel) or isABike or IsThisModelAQuadbike(vehModel) then
        DisableControlAction(0, 107, true)
        DisableControlAction(0, 108, true)
        DisableControlAction(0, 109, true)
        DisableControlAction(0, 110, true)
        DisableControlAction(0, 111, true)
        DisableControlAction(0, 112, true)
        DisableControlAction(0, 122, true)

        local health = GetVehicleEngineHealth(vehicle)
        if health < (1000.0 - CFG.RealVehicleHealth) then
            if health < CFG.RealVehicleHealth * CFG.EngineSmokePercent then
                SetVehicleEngineOn(vehicle, false, true)
            end

            if health > 300.0 then
                SetVehicleEngineHealth(vehicle, 300.0)
            end
        elseif health < engineSmokeThreshold then
            SetVehicleEngineHealth(vehicle, 150) -- 150 to get a good smoke effect
        end

        if isABike then
            disabledRagdoll = true
            SetPedCanRagdoll(CPlayer().Ped, false)
        end
    end

    ModifyVehicleTopSpeed(vehicle, 0.0)
    SetVehicleCheatPowerIncrease(vehicle, 1.0)

    if timeNow - lastFuelTick > FUEL_TICK_DELAY then
        lastFuelTick = timeNow
        m.TickFuelLevel(vehicle, vehSpeed)
    end

    if not CPlayer().Dead and not IsPauseMenuActive() then
        local shouldUpdateHudUi = false

        if not vehicleHudVisible then
            vehicleHudVisible = true
            vehicleHudUiMessage.showHud = true

            shouldUpdateHudUi = true
        else
            if timeNow - lastVehicleHudUiMessageAt > 50 then
                shouldUpdateHudUi = true
            end
        end

        if shouldUpdateHudUi then
            vehicleHudUiMessage.speedKmh = vehSpeedKmh

            local fuel = m.GetVehicleFuelLevel(vehicle)
            local maxFuel = m.GetVehicleMaxFuelLevel(vehicle)

            vehicleHudUiMessage.fuel = fuel
            vehicleHudUiMessage.maxFuel = maxFuel

            local _, lightsOn, highbeamsOn = GetVehicleLightsState(vehicle)

            vehicleHudUiMessage.lightsOn = lightsOn == 1 and highbeamsOn == 0
            vehicleHudUiMessage.feuRoute = lightsOn == 1 and highbeamsOn == 1

            local vehIndicatorLight = GetVehicleIndicatorLights(vehicle)
            vehicleHudUiMessage.leftIndicatorLight = vehIndicatorLight == 1 or vehIndicatorLight == 3
            vehicleHudUiMessage.rightIndicatorLight = vehIndicatorLight == 2 or vehIndicatorLight == 3

            lastVehicleHudUiMessageAt = timeNow

            vehicleHudFrame:SendMessage(vehicleHudUiMessage)
            table.wipe(vehicleHudUiMessage)
        end
    else
        hideVehicleHud()
    end
end

-- NOTE(YANN): reduce these values with caution, it may lead to a lot of false positives
local HEIGHT_CHEAT_TIMEOUT <const> = 2000
local HEIGHT_THRESHOLD <const> = 2.1

local acVehicleHeights = {}

local function isVehicleManipulatedByCheater(vehicle)
    if not DoesEntityExist(vehicle) then
        return false
    end

    local vehicleType = GetVehicleTypeRaw(vehicle)
    if vehicleType == VEHICLE_TYPE_PLANE or vehicleType == VEHICLE_TYPE_HELICOPTER then
        local attachedEntity = GetEntityAttachedTo(vehicle)
        if DoesEntityExist(attachedEntity) then
            if DoesEntityExist(GetEntityAttachedTo(attachedEntity)) then
                return true
            end
        end
    end

    if CPlayer.HasPermission("access_admin_menu") and adminMod.IsInStaffMode() then
        return false
    end

    -- only check stationary vehicles (z velocity is 0)
    local velocity = GetEntityVelocity(vehicle)
    if velocity.z == 0 then
        local heightFromGround = GetEntityHeightAboveGround(vehicle)
        if heightFromGround > HEIGHT_THRESHOLD then
            local timeout = acVehicleHeights[vehicle]
            local gameTimer = GetGameTimer()

            if not timeout then
                acVehicleHeights[vehicle] = gameTimer + HEIGHT_CHEAT_TIMEOUT
                SEED.SetTimeout(HEIGHT_CHEAT_TIMEOUT * 2, function()
                    acVehicleHeights[vehicle] = nil
                end)
            elseif gameTimer > timeout then
                return true
            end
        end
    end

    return false
end

---@return table
function m.GetAllVehicles(forceRefresh)
    local currentTimer = GetGameTimer()

    if not cachedVehicles or (currentTimer - lastVehiclesRequest) > LAST_VEHICLES_REQUEST_COOLDOWN or forceRefresh then
        lastVehiclesRequest = currentTimer

        local p = promise.new()
        m:EmitServerCb('getVehiclesSettings', function(vehiclesSettings)
            local vehiclesModels = GetAllVehicleModels()
            local vehicles = {}

            if not vehiclesSettings then
                p:resolve()
                return
            end

            for i = 1, #vehiclesModels do
                local vehicleSettings = vehiclesSettings[ujoaat(vehiclesModels[i])]

                local vehicle = {
                    model = vehiclesModels[i],
                    price = vehicleSettings and vehicleSettings.price or 0
                }

                if vehicleSettings then
                    vehicle.category = vehicleSettings.category
                end

                vehicles[#vehicles + 1] = vehicle
            end

            cachedVehicles = vehicles
            p:resolve()
        end)

        Citizen.Await(p)
    end

    return cachedVehicles
end

---@param vehicleModel string
function m.UncacheVehicle(vehicleModel)
    for i = #cachedVehicles, 1, -1 do
        local vehicle = cachedVehicles[i]

        if vehicle.model == vehicleModel then
            table.remove(cachedVehicles, i)
            break
        end
    end
end

SEED.On('playerEnteredVehicle', function(vehicle)
    while CPlayer().Vehicle == vehicle do
        if not CPlayer().IsDriver then
            hideVehicleHud()

            local vehState = Entity(vehicle).state
            vehState:set("isHandlingFuel", false, false)

            goto continue
        end

        inVehicleDriverTick(vehicle)

        ::continue::
        Wait(0)
    end
end)

SEED.On('playerExitedVehicle', function(vehicleExited, seat)
    if seat ~= -1 then
        return
    end

    hideVehicleHud()

    if disabledRagdoll then
        SetPedCanRagdoll(CPlayer().Ped, true)
    end

    if DoesEntityExist(vehicleExited) then
        local vehState = Entity(vehicleExited).state
        vehState:set("isHandlingFuel", false, false)
    end
end)

local noCollisionEntities = {}
local noCollisionEntitiesLen = 0

-- Anti Carkill
if not IS_PROJECT_ATTRIBUTE('wl') then
    m:Thread(function()
        SetWeaponDamageModifier(`weapon_rammed_by_car`, 0.0)
        SetWeaponDamageModifier(`weapon_run_over_by_car`, 0.0)

        local GetActivePlayers = GetActivePlayers
        local GetPlayerPed = GetPlayerPed
        local IsPedInAnyVehicle = IsPedInAnyVehicle
        local SetEntityNoCollisionEntity = SetEntityNoCollisionEntity

        while true do
            local activePlayers = GetActivePlayers()

            for i = 1, #activePlayers do
                local target = activePlayers[i]
                local targetPed = GetPlayerPed(target)

                if not IsPedInAnyVehicle(targetPed, false) then
                    for j = 1, noCollisionEntitiesLen do
                        SetEntityNoCollisionEntity(targetPed, noCollisionEntities[j], true)
                        SetEntityNoCollisionEntity(noCollisionEntities[j], targetPed, true)
                    end
                end
            end

            Wait(0)
        end
    end)
end

m:Thread(function()
    local VEH_UNLOCKED_RATE <const> = CHECK_SERVER(eServerType.HURRICANE) and 0.0 or 0.4
    local vehUnlockedRate <const> = VEH_UNLOCKED_RATE == 0.0 and 0.0 or 1 / VEH_UNLOCKED_RATE

    local randomPop = rageE.RandomPopulation

    local lastDamageSyncAt = 0
    local lastPopulationDoorLocksAt = 0

    local doDamageSync = false
    local doPopulationDoorLocks = false

    local vehiclesToSyncDamages = {}
    local vehiclesToSyncDamagesLen = 0

    local _noCollisionEntities = {}
    local _noCollisionEntitiesLen = 0

    local playerPed = nil

    local NetworkGetEntityIsNetworked = NetworkGetEntityIsNetworked
    local NetworkHasControlOfEntity = NetworkHasControlOfEntity
    local NetworkGetEntityOwner = NetworkGetEntityOwner
    local Entity = Entity
    local GetEntitySpeed = GetEntitySpeed
    local SetVehicleDoorsLocked = SetVehicleDoorsLocked
    local GetEntityModel = GetEntityModel
    local IsThisModelACar = IsThisModelACar
    local IsThisModelABike = IsThisModelABike
    local IsThisModelAQuadbike = IsThisModelAQuadbike
    local SetVehicleAutoRepairDisabled = SetVehicleAutoRepairDisabled
    local NetworkGetNetworkIdFromEntity = NetworkGetNetworkIdFromEntity
    local GetEntityPopulationType = GetEntityPopulationType
    local GetVehicleDoorLockStatus = GetVehicleDoorLockStatus
    local IsVehicleSeatFree = IsVehicleSeatFree
    local GetPedInVehicleSeat = GetPedInVehicleSeat
    local GetVehiclePedIsUsing = GetVehiclePedIsUsing
    local GetEntityAttachedTo = GetEntityAttachedTo
    local GetVehiclePedIsTryingToEnter = GetVehiclePedIsTryingToEnter
    local GetHashKey = GetHashKey

    local function tickVehicle(vehicle, hasNetControl)
        -- Anti Carkill

        local vehicleModel = GetEntityModel(vehicle)
        local noCollision = not IsEntityVisible(vehicle)

        if IsThisModelAHeli(vehicleModel) then
            local driverPed = GetPedInVehicleSeat(vehicle, -1)
            if driverPed > 0 then
                local tf = Player(NetworkGetPlayerIndexFromPed(driverPed)).state.tf
                if tf and tf < 3 then
                    noCollision = true
                end
            end
        elseif GetEntitySpeed(vehicle) > 1.1 then -- 1.1 m/s == 4 km/h
            if
                IsThisModelACar(vehicleModel) or
                IsThisModelABike(vehicleModel) or
                IsThisModelAQuadbike(vehicleModel)
            then
                noCollision = true
            end
        end

        if noCollision then
            _noCollisionEntitiesLen = _noCollisionEntitiesLen + 1
            _noCollisionEntities[_noCollisionEntitiesLen] = vehicle
        end

        -- FIX: Needed for proper guardian repairs detection
        SetVehicleAutoRepairDisabled(vehicle, true)
        if hasNetControl then
            local vehState = nil

            -- TODO: This will probably need some optimization
            if doDamageSync then
                lastDamageSyncAt = GetGameTimer()

                if not vehState then
                    vehState = Entity(vehicle).state
                end

                if vehState.identifier then
                    vehiclesToSyncDamagesLen = vehiclesToSyncDamagesLen + 1
                    vehiclesToSyncDamages[vehiclesToSyncDamagesLen] = {
                        NetworkGetNetworkIdFromEntity(vehicle),
                        m.GetVehicleDamagesSyncedProps(vehicle)
                    }
                end
            end

            if doPopulationDoorLocks then
                lastPopulationDoorLocksAt = GetGameTimer()

                if randomPop[GetEntityPopulationType(vehicle)] then
                    local vehDoorLockStatus = GetVehicleDoorLockStatus(vehicle)

                    if vehDoorLockStatus == 0 or vehDoorLockStatus == 1 then
                        if not vehState then
                            vehState = Entity(vehicle).state
                        end

                        if not vehState.initLock and not IsVehicleSeatFree(vehicle, -1) then
                            local driverPed = GetPedInVehicleSeat(vehicle, -1)

                            if driverPed > 0 then
                                vehState:set('initLock', true, true)

                                if driverPed ~= playerPed and randomPop[GetEntityPopulationType(driverPed)] then
                                    if vehUnlockedRate == 0 or (GetHashKey(NetworkGetNetworkIdFromEntity(vehicle)) & 0xFFFFFFFF) % vehUnlockedRate > 0 then
                                        SetVehicleDoorsLocked(vehicle, 2)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    while true do
        local vehicles = GAME.GetVehicles()

        local playerId = CPlayer().ID
        playerPed = CPlayer().Ped

        local timeNow = GetGameTimer()
        doDamageSync = timeNow > lastDamageSyncAt + 15000
        doPopulationDoorLocks = timeNow > lastPopulationDoorLocksAt + 1000

        _noCollisionEntities = {}
        _noCollisionEntitiesLen = 0

        for i = 1, #vehicles do
            local vehicle = vehicles[i]

            -- Should be in guardian but it improves performance to put this in one loop
            local wasDeleted = false
            local isNetworked = NetworkGetEntityIsNetworked(vehicle)
            local hasNetControl = isNetworked and (NetworkHasControlOfEntity(vehicle) and NetworkGetEntityOwner(vehicle) == playerId)

            if hasNetControl then
                local attachCheat = GetEntityAttachedTo(vehicle) == playerPed and GetVehiclePedIsUsing(playerPed) ~= vehicle and GetVehiclePedIsTryingToEnter(playerPed) ~= vehicle
                if attachCheat or isVehicleManipulatedByCheater(vehicle) then
                    GAME.DeleteEntity(vehicle)
                    wasDeleted = true
                end
            end

            if not wasDeleted then
                tickVehicle(vehicle, hasNetControl)
            end
        end

        local oldNoCollisionEntities = noCollisionEntities
        noCollisionEntities = _noCollisionEntities
        noCollisionEntitiesLen = _noCollisionEntitiesLen
        table.wipe(oldNoCollisionEntities)

        if vehiclesToSyncDamagesLen > 0 then
            m.SyncVehiclesDamages(vehiclesToSyncDamages)
            table.wipe(vehiclesToSyncDamages)
            vehiclesToSyncDamagesLen = 0
        end

        Wait(100)
    end
end)

m:OnStart(function()
    if MATCH_PROJECT('rp:life') then
        personalMenu.GetPersonalMenu(m.AddVehicleMenu)
    end

    qTarget.AddVehicle({
        options = {
            {
                icon = 'fa-solid fa-id-card-clip',
                label = i18n('copy_driver_id'),
                action = function(vehicleEntity)
                    local driverPed = GetPedInVehicleSeat(vehicleEntity, -1)
                    if driverPed == 0 then
                        return
                    end

                    local player = NetworkGetPlayerIndexFromPed(driverPed)
                    local playerServerId = GetPlayerServerId(player)
                    if playerServerId < 1 then
                        return
                    end

                    SEED.CopyToClipboard(tostring(playerServerId))
                    GAME.Notification(i18n('player_id_copied'))
                end
            }
        },
        distance = 5.0
    })
end)
