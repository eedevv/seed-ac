--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CWeapons : SHWeapons
local m = iAm('weapons')

---@type CFGWeapons
local CFG = m:CFG()

local inventoryMod = Modules.Get('inventory')
local environment = Modules.Get('environment')
local qTarget = Modules.Get('qtarget')
local vehicleMod = Modules.Get('vehicle')

local CONTROL_FLAGS <const> = (1 << 8) + (1 << 9)

local lastAimTime = 0
local lastReloadTime = 0
local lastShootTime = 0

-- Hashes with no registered Weapon, e.g. the water cannon damage source.
local UNREGISTERED_WEAPON_PARAMETERS <const> = { anim = true }

local function getWeaponExtraInfo(weaponHash)
    local weapon = weaponHash and m.GetWeapon(weaponHash)
    if not weapon then
        return UNREGISTERED_WEAPON_PARAMETERS
    end

    return weapon.parameters
end

-- Tracked so clearing the parameter can restore the game default instead of
-- leaving the last configured value in place.
local weaponsWithDamageModifier = {}

---@param weapon WeaponGTA5
function m.ApplyWeaponDamageModifier(weapon)
    local damageModifier = weapon.parameters.damageModifier

    if damageModifier then
        weaponsWithDamageModifier[weapon.hash] = true
        SetWeaponDamageModifier(weapon.hash, damageModifier)
    elseif weaponsWithDamageModifier[weapon.hash] then
        weaponsWithDamageModifier[weapon.hash] = nil
        SetWeaponDamageModifier(weapon.hash, 1.0)
    end
end

function m.RefreshWeaponsDamageModifiers()
    for _, weapon in pairs(m.Weapons) do
        m.ApplyWeaponDamageModifier(weapon)
    end
end

local disabledMeleeActions <const> = {
    -- Stealth kills
    `ACT_stealth_kill_a`, -- Lethal
    `ACT_stealth_kill_a_gardener`, -- Lethal
    `ACT_stealth_kill_b`, -- Lethal
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_weapon`,

    `AR_stealth_kill_a`, -- Lethal
    `AR_stealth_kill_a_gardener`, -- Lethal
    `AR_stealth_kill_b`, -- Lethal
    `AR_stealth_kill_c`,
    `AR_stealth_kill_d`,
    `AR_stealth_kill_knife`, -- Lethal
    `AR_stealth_kill_bat`,
    `AR_stealth_kill_small_wpn`,

    -- Takedowns
    `ACT_failed_takedown_front`,
    `ACT_takedown_front_a`,
    `ACT_takedown_front_b`,
    `ACT_takedown_front_c`,
    `ACT_takedown_front_d`,
    `ACT_takedown_front_e`,
    `ACT_takedown_front_g`,
    `ACT_takedown_front_h`,
    `ACT_failed_takedown_rear`,
    `ACT_takedown_rear_a`,
    `ACT_takedown_rear_b`,
    `ACT_takedown_rear_c`,

    `ACT_takedown_front_psycho`,
    `ACT_takedown_front_psycho_b`,
    `ACT_takedown_front_psycho_c`,
    `ACT_takedown_rear_psycho`,
    `ACT_takedown_rear_psycho_b`,
    `ACT_takedown_rear_psycho`,

    --`ACT_takedown_front_knife_a`,
    --`ACT_takedown_front_knife_b`,
    --`ACT_takedown_front_knife_c`,
    --`ACT_takedown_rear_knife_a`,
    --`ACT_takedown_rear_knife_b`,
    --`ACT_takedown_rear_knife_c`,

    `ACT_takedown_front_armed_long`,
    `ACT_takedown_front_armed_short`,
    `ACT_takedown_front_armed_long_vs_ai`,
    `ACT_takedown_front_armed_short_vs_ai`,
    `ACT_takedown_rear_armed_long`,
    `ACT_takedown_rear_armed_short`,

    `AR_failed_takedown_front`,
    `AR_takedown_front_a`,
    `AR_takedown_front_b`,
    `AR_takedown_front_c`,
    `AR_takedown_front_d`,
    `AR_takedown_front_e`,
    `AR_takedown_front_g`,
    `AR_takedown_front_h`,
    `AR_failed_takedown_rear`,
    `AR_takedown_rear`,
    `AR_takedown_rear_b`,
    `AR_takedown_rear_c`,

    --`AR_takedown_front_psycho`,
    --`AR_takedown_front_psycho_b`,
    --`AR_takedown_front_psycho_c`,
    --`AR_takedown_rear_psycho`,
    --`AR_takedown_rear_psycho_b`,

    --`AR_failed_takedown_front_bat`,
    --`AR_takedown_front_bat`,
    --`AR_failed_takedown_rear_bat`,
    --`AR_takedown_rear_bat`,

    `AR_failed_takedown_front_small_wpn`,
    `AR_takedown_front_small_wpn`,
    `AR_failed_takedown_rear_small_wpn`,
    `AR_takedown_rear_small_wpn`,

    --`AR_takedown_front_hatchet_a`,
    --`AR_takedown_front_hatchet_b`,
    --`AR_takedown_rear_hatchet_a`,
    --`AR_takedown_rear_hatchet_b`,

    --`AR_takedown_front_machete_a`,
    --`AR_takedown_front_machete_b`,
    --`AR_takedown_rear_machete_a`,
    --`AR_takedown_rear_machete_b`,

    `AR_takedown_front_pistol`,
    `AR_takedown_rear_pistol`,

    `AR_takedown_front_rifle`,
    `AR_takedown_rear_rifle`,

    `AR_takedown_front_thrown`,
    `AR_takedown_rear_thrown`,

    --`AR_failed_takedown_front_knife`,
    --`AR_takedown_front_knife`,
    --`AR_takedown_front_knife_b`,
    --`AR_takedown_front_knife_c`,
    --`AR_failed_takedown_rear_knife`,
    --`AR_takedown_rear_knife`,
    --`AR_takedown_rear_knife_b`,
    --`AR_takedown_rear_knife_c`
}

local fuelTargetsActive = false
local REFUEL_VEHICLE_LABEL = "Remplir d'essence"

local function refuelVehicleWithPetrolCan(vehicle)
    local weaponName, weaponUniqueId = m.activeWeapon.name, m.activeWeapon.uid
    local weaponInvItem = m.activeWeapon.item
    if vehicleMod.IsVehicleElectric(vehicle) then
        GAME.Notification("~r~Ce véhicule est électrique")
        return
    end

    qTarget.PauseTarget(true)

    local shouldGoToCoords = true
    local animPlayerPedCoords = nil
    local animPlayerPedHeading = nil

    local vehicleModel = GetEntityModel(vehicle)
    if not IsThisModelABoat(vehicleModel) and not IsThisModelAJetski(vehicleModel) then
        local boneIndex = GetEntityBoneIndexByName(vehicle, 'wheel_lr')

        if boneIndex ~= -1 then
            local boneCoords = GetWorldPositionOfEntityBone(vehicle, boneIndex)
            local boneRotation = GetEntityBoneRotation(vehicle, boneIndex)

            local vehicleCoords = GetEntityCoords(vehicle)
            local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.7, 0.0, 0.0)

            animPlayerPedCoords = vec3((boneCoords + (vehicleCoords - vehicleOffsetCoords)).xy, CPlayer().Coords.z)
            animPlayerPedHeading = (boneRotation.z + 270.0) % 360
        else
            local vehicleCoords = GetEntityCoords(vehicle)
            local vehicleOffsetCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0.7, 1.0, 0.0)

            animPlayerPedCoords = vec3(vehicleCoords.x, vehicleCoords.y, vehicleOffsetCoords.z)
            animPlayerPedHeading = GetEntityHeading(vehicle)
        end
    else
        shouldGoToCoords = false
        animPlayerPedCoords = CPlayer().Coords
        animPlayerPedHeading = CPlayer().Heading
    end

    local idleDict <const> = 'timetable@gardener@filling_can'
    local freeIdleDict = GAME.RequestAnimDict(idleDict)

    GAME.StartPedSequenceTask(CPlayer().Ped, function(sequenceId)
        if shouldGoToCoords then
            TaskGoStraightToCoord(sequenceId, animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 1.0, 3000, animPlayerPedHeading, 0.0)
        end

        TaskPlayAnimAdvanced(sequenceId, idleDict, 'gar_ig_5_filling_can', animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading - 45.0, 2.0, 8.0, -1, rageE.AF.LOOPING, 0.0, 2, 0)
    end, shouldGoToCoords and 1 or 0)

    local refuelingDict <const> = 'weapon@w_sp_jerrycan'
    local freeRefuelingDict = GAME.RequestAnimDict(refuelingDict)

    m:Thread(function()
        local isRefueling = false
        local lastLitterDrawnTimer = 0
        local littersPutInVehicle = 0

        local cancelActionKeys = { 30, 31, 32, 33, 34, 35 }

        while true do
            if m.activeWeapon?.name ~= weaponName or m.activeWeapon?.uid ~= weaponUniqueId then
                break
            end

            local playerPed = CPlayer().Ped
            local playerCoords = CPlayer().Coords
            local vehicleCoords = GetEntityCoords(vehicle)

            if #(playerCoords - vehicleCoords) > 5.0 then
                GAME.Notification("Vous êtes trop loin du véhicule")
                break
            end

            SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)

            DisableControlAction(0, 22, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisablePlayerFiring(playerPed, true)

            local cancelActionKeyPressed = false

            for i = 1, #cancelActionKeys do
                if IsDisabledControlPressed(0, cancelActionKeys[i]) then
                    cancelActionKeyPressed = true
                    break
                end
            end

            if cancelActionKeyPressed then
                break
            end

            if not isRefueling then
                GAME.HelpText("Maintenez ~INPUT_ATTACK~ pour remplir le véhicule.")

                if IsDisabledControlJustPressed(0, 24) then
                    isRefueling = true
                    lastLitterDrawnTimer = GetGameTimer()

                    StopAnimTask(playerPed, idleDict, 'gar_ig_5_filling_can', 4.0)
                    local animFlags = rageE.AF.LOOPING | rageE.AF.UPPERBODY
                    SetEntityHeading(playerPed, animPlayerPedHeading)
                    TaskPlayAnimAdvanced(CPlayer().Ped, refuelingDict, "fire", animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading, 4.0, 8.0, -1, animFlags, 0.0, 0, 0)
                end
            else
                local vehicleNewFuelLevel = vehicleMod.GetVehicleFuelLevel(vehicle) + littersPutInVehicle

                if vehicleNewFuelLevel < vehicleMod.GetVehicleMaxFuelLevel(vehicle) then
                    local timeNow = GetGameTimer()
                    GAME.MissionText(("Remplissage en cours... (~y~<b>%u/%uL</b>~s~ restants)"):format(weaponInvItem.extra.litters, 20))

                    if lastLitterDrawnTimer + 1000 < timeNow then
                        lastLitterDrawnTimer = timeNow
                        weaponInvItem.extra.litters = math.max(weaponInvItem.extra.litters - 1, 0)
                        littersPutInVehicle = littersPutInVehicle + 1
                    end
                else
                    GAME.MissionText("~r~Remplissage impossible, le véhicule est plein")
                end

                if IsDisabledControlJustReleased(0, 24) then
                    isRefueling = false

                    StopAnimTask(playerPed, refuelingDict, "fire", -4.0)
                    local animFlags = rageE.AF.UPPERBODY
                    TaskPlayAnimAdvanced(playerPed, refuelingDict, "fire_outro", animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading, 8.0, 8.0, 1000, animFlags, 0.0, 0, 0)
                    Wait(1000)
                    TaskPlayAnimAdvanced(CPlayer().Ped, idleDict, 'gar_ig_5_filling_can', animPlayerPedCoords.x, animPlayerPedCoords.y, animPlayerPedCoords.z, 0.0, 0.0, animPlayerPedHeading - 45.0, 2.0, 8.0, -1, rageE.AF.LOOPING, 0.0, 2, 0)
                    SetEntityAnimCurrentTime(CPlayer().Ped, idleDict, 'gar_ig_5_filling_can', 0.0)
                end
            end

            Wait(0)
        end

        if littersPutInVehicle > 0 then
            local vehicleFuelLevel = vehicleMod.GetVehicleFuelLevel(vehicle)
            vehicleMod.SetVehicleFuelLevel(vehicle, vehicleFuelLevel + littersPutInVehicle)
            m:EmitServer('canisterConsumed', weaponName, weaponUniqueId, littersPutInVehicle)
            weaponInvItem:emit('extraUpdated', 'litters', { new = weaponInvItem.extra.litters - littersPutInVehicle, old = weaponInvItem.extra.litters })
        end

        freeIdleDict()
        freeRefuelingDict()

        ClearPedTasks(CPlayer().Ped)
        SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)

        qTarget.PauseTarget(false)
    end)
end

local function petrolCanEquippedTick()
    if not m.activeWeapon?.item?.extra?.litters then
        return
    end

    if fuelTargetsActive then
        return
    end

    fuelTargetsActive = true
    local weaponName, weaponUniqueId = m.activeWeapon.name, m.activeWeapon.uid

    qTarget.AddVehicle({
        options = {
            {
                icon = 'fa-solid fa-oil-can',
                label = REFUEL_VEHICLE_LABEL,
                action = refuelVehicleWithPetrolCan,
                isExclusive = true,
                canInteract = function(entity)
                    local boneIndex = GetEntityBoneIndexByName(entity, 'wheel_lr')
                    if boneIndex == -1 then
                        return true
                    end

                    local boneCoords = GetWorldPositionOfEntityBone(entity, boneIndex)
                    return #(CPlayer().Coords - boneCoords) < 5.0
                end
            }
        },
        distance = 5.0
    })

    m:Thread(function()
        while m.activeWeapon?.name == weaponName and m.activeWeapon?.uid == weaponUniqueId do
            Wait(0)
        end

        fuelTargetsActive = false
        qTarget.RemoveVehicle(REFUEL_VEHICLE_LABEL)
    end)
end

function m.GetTimeSinceLastAim(gameTimer)
    return (gameTimer or GetGameTimer()) - lastAimTime
end

function m.GetTimeSinceLastReload(gameTimer)
    return (gameTimer or GetGameTimer()) - lastReloadTime
end

function m.GetTimeSinceLastShoot(gameTimer)
    return (gameTimer or GetGameTimer()) - lastShootTime
end

m:OnStart(function()
    m:Thread(function()
        SetWeaponsNoAutoreload(true)
        SetWeaponsNoAutoswap(true)
        SetFlashLightKeepOnWhileMoving(true)

        m.RefreshWeaponsDamageModifiers()

        for i = 1, #disabledMeleeActions do
            RemoveStealthKill(disabledMeleeActions[i], false)
        end
    end)

    local canFire = true

    local function disablePlayerFiring()
        canFire = false

        m:ThreadNow(function()
            while not canFire do
                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                DisablePlayerFiring(CPlayer().Ped, true)
                Wait(0)
            end
        end)
    end

    function m.PlayWeaponAnim(oldWeaponHash, newWeaponHash, outroPlayed, introPlayed)
        local pedParachuteState = GetPedParachuteState(CPlayer().Ped)

        if not CPlayer().Exist or CPlayer().Dead or not CPlayer().OnFoot or pedParachuteState == 1 or pedParachuteState == 2 then
            if outroPlayed then outroPlayed() end
            if introPlayed then introPlayed() end
            return
        end

        oldWeaponHash, newWeaponHash = normalizeHash(oldWeaponHash), normalizeHash(newWeaponHash)
        local shouldPlayOutro = getWeaponExtraInfo(oldWeaponHash)?.anim
        local shouldPlayIntro = getWeaponExtraInfo(newWeaponHash)?.anim

        if not shouldPlayIntro and not shouldPlayOutro then
            if outroPlayed then outroPlayed() end
            if introPlayed then introPlayed() end
            return
        end

        disablePlayerFiring()
        local freeDict = GAME.RequestAnimDict('reaction@intimidation@1h')

        if shouldPlayOutro then
            local coords = CPlayer().Coords
            TaskPlayAnimAdvanced(CPlayer().Ped, 'reaction@intimidation@1h', 'outro', coords.x, coords.y, coords.z, 0.0, 0.0, CPlayer().Heading, 8.0, 3.0, -1, 50, 0.0, 0, 0)
            if not shouldPlayIntro then freeDict() end
            Wait(1600)
        end

        if outroPlayed then
            local success = outroPlayed()

            if not success then
                shouldPlayIntro = false

                if shouldPlayOutro then
                    freeDict()
                end
            end
        end

        if shouldPlayIntro then
            local coords = CPlayer().Coords
            TaskPlayAnimAdvanced(CPlayer().Ped, 'reaction@intimidation@1h', 'intro', coords.x, coords.y, coords.z, 0.0, 0.0, CPlayer().Heading, 8.0, 3.0, -1, 50, 0.0, 0, 0)
            freeDict()
            Wait(1000)

            if introPlayed then introPlayed() end
            Wait(2000)

            StopAnimTask(CPlayer().Ped, 'reaction@intimidation@1h', 'intro', -4.0)
            canFire = true
        else
            if introPlayed then introPlayed() end
            StopAnimTask(CPlayer().Ped, 'reaction@intimidation@1h', 'outro', -4.0)
            canFire = true
        end
    end

    local function startBadAspectRatioTick()
        AddTextEntry('invalid_aspectratio', "Le format d'affichage n'est pas autorisé car il donne un avantage injuste dans les combats.\n\nPour continuer à jouer appuyez sur ~y~ECHAP > Paramètres > Graphismes avancés > Format d'affichage~s~ et choisissez un autre format.")
        local invalidRatioDetected = false

        while true do
            Wait(0)

            local screenResX, screenResY = GetActiveScreenResolution()
            local screenRatio = screenResX / screenResY

            local aspectRatio = GetAspectRatio(true)

            if aspectRatio <= 1.5 or screenRatio - aspectRatio > 0.15 then
                if not invalidRatioDetected then
                    invalidRatioDetected = true
                end

                SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)

                SetTextScale(0.0, 0.4)
                SetTextFont(0)
                SetTextColour(255, 255, 255, 255)
                SetTextDropshadow(0, 0, 0, 0, 255)
                SetTextDropShadow()
                SetTextOutline()
                SetTextCentre(true)

                BeginTextCommandDisplayText('invalid_aspectratio')
                EndTextCommandDisplayText(0.5, 0.5)

                DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 230)
            else
                if invalidRatioDetected then
                    invalidRatioDetected = false
                    SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)
                end
            end
        end
    end

    if not DEV then
        local function onPlayerSpawned(spawn, firstSpawn)
            if not firstSpawn then return end
            SEED.RemoveListener('playerSpawned', onPlayerSpawned)
            startBadAspectRatioTick()
        end

        SEED.On('playerSpawned', onPlayerSpawned)
    end

    m:Thread(function()
        local crosshairDisabled = false

        local lastPauseMenuExitedTime = 0
        local isPauseMenuMarkedActive = IsPauseMenuActive()

        local DISABLE_STRAFE <const> = CHECK_SERVER_ID("hurricane")

        local VIEW_MODE_CONTEXT = {
            ON_FOOT = 0,
            IN_VEHICLE = 1,
            ON_BIKE = 2,
            IN_BOAT = 3,
            IN_AIRCRAFT = 4,
            IN_SUBMARINE = 5,
            IN_HELI = 6,
            IN_TURRET = 7
        }

        local VEHICLES_VIEW_MODE_CONTEXTS = {
            [VIEW_MODE_CONTEXT.IN_VEHICLE] = true,
            [VIEW_MODE_CONTEXT.ON_BIKE] = true,
            [VIEW_MODE_CONTEXT.IN_BOAT] = true,
            [VIEW_MODE_CONTEXT.IN_AIRCRAFT] = true,
            [VIEW_MODE_CONTEXT.IN_SUBMARINE] = true,
            [VIEW_MODE_CONTEXT.IN_HELI] = true,
            [VIEW_MODE_CONTEXT.IN_TURRET] = true
        }

        local VIEW_MODE = {
            THIRD_PERSON_NEAR = 0,
            THIRD_PERSON_MEDIUM = 1,
            THIRD_PERSON_FAR = 2,
            CINEMATIC = 3,
            FIRST_PERSON = 4
        }

        local WHITELIST = {
            [8] = true,
            [10] = true,
            [13] = true,
            [14] = true,
            [15] = true,
            [16] = true,
            [17] = true,
            [18] = true,
            [19] = true,
            [20] = true,
            [21] = true,
            [22] = true
        }

        while true do
            Wait(0)

            do
                local isPauseMenuActive = IsPauseMenuActive()
                if isPauseMenuMarkedActive ~= isPauseMenuActive then
                    isPauseMenuMarkedActive = isPauseMenuActive

                    if not isPauseMenuActive then
                        lastPauseMenuExitedTime = GetGameTimer()
                    end
                end
            end

            DisplayAmmoThisFrame(true)

            local PlayerWeapon = CPlayer().Weapon
            local PlayerPed = CPlayer().Ped

            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.DisablePlayerCombatRoll, true)

            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.PreventAllMeleeTakedowns, true)
            SetPedResetFlag(PlayerPed, rageE.PedResetFlags.PreventAllStealthKills, true)

            if PlayerWeapon ~= `weapon_unarmed` and PlayerWeapon ~= `object` and PlayerWeapon ~= `weapon_object` and not IsPedArmed(PlayerPed, 1) then
                SetPlayerLockon(CPlayer().ID, false)

                DisableControlAction(0, 99, true)
                DisableControlAction(0, 100, true)

                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)

                local timeNow = GetGameTimer()

                if timeNow - lastPauseMenuExitedTime <= 600 then
                    DisableControlAction(0, 24)
                    DisableControlAction(0, 25)
                    DisableControlAction(0, 68)
                    DisableControlAction(0, 91)
                end

                if GAME.IsPressingAimControl() then
                    lastAimTime = timeNow
                end

                if IsPedReloading(PlayerPed) then
                    lastReloadTime = timeNow
                end

                if IsPedShooting(PlayerPed) then
                    lastShootTime = timeNow
                end

                local timeSinceLastAim = m.GetTimeSinceLastAim(timeNow)
                local timeSinceLastReload = m.GetTimeSinceLastReload(timeNow)

                local isAnyAimCam = IsAimCamActive() or IsAimCamThirdPersonActive() or IsFirstPersonAimCamActive()

                if (isAnyAimCam or timeSinceLastAim < 300) or timeSinceLastReload < 300 then
                    if DISABLE_STRAFE then
                        DisableControlAction(0, 21, true) -- INPUT_SPRINT
                    end
                end

                local Player = CPlayer()
                if Player.InVehicle then
                    if CFG.WeaponInHandInVehicle and not (GetCurrentPedWeapon(PlayerPed, false)) then
                        SetPedCurrentWeaponVisible(PlayerPed, true, false, false, false)
                    end

                    if CFG.AllowDriveBy and timeSinceLastAim <= 250 then
                        -- Disable zoom
                        DisableControlAction(0, 0 --[[INPUT_NEXT_CAMERA]], true)

                        ShowHudComponentThisFrame(14)

                        local viewModeContext = GetCamActiveViewModeContext()
                        if VEHICLES_VIEW_MODE_CONTEXTS[viewModeContext] and (GetResourceState('ENDA') ~= 'started' or WHITELIST[GetVehicleClass(Player.Vehicle)] ~= nil or Player.IsDriver) then
                            if GetCamViewModeForContext(viewModeContext) ~= VIEW_MODE.FIRST_PERSON then
                                SetCamViewModeForContext(viewModeContext, VIEW_MODE.FIRST_PERSON)
                            end
                        end
                    end
                end

                local weaponExtraData = getWeaponExtraInfo(PlayerWeapon)

                if weaponExtraData then
                    if weaponExtraData.infiniteAmmo then
                        SetPedInfiniteAmmo(PlayerPed, true, PlayerWeapon)
                        SetPedInfiniteAmmoClip(PlayerPed, true)
                    else
                        SetPedInfiniteAmmo(PlayerPed, false, PlayerWeapon)
                        SetPedInfiniteAmmoClip(PlayerPed, false)
                    end
                else
                    SetPedInfiniteAmmo(PlayerPed, false, PlayerWeapon)
                    SetPedInfiniteAmmoClip(PlayerPed, false)
                end

                if weaponExtraData then
                    if crosshairDisabled and not weaponExtraData.scoped then
                        HideHudComponentThisFrame(14)
                    end

                    if weaponExtraData.blockedInput and not CHECK_SERVER(eServerType.HURRICANE) then
                        for i = 1, #weaponExtraData.blockedInput do
                            DisableControlAction(0, weaponExtraData.blockedInput[i], true)
                        end
                    end

                    if CPlayer().Shooting then
                        if weaponExtraData.recoil then
                            SetWeaponRecoilShakeAmplitude(PlayerWeapon, weaponExtraData.recoil)
                        end
                    end
                end
            else
                SetPlayerLockon(CPlayer().ID, true)
            end

            if IsControlJustPressed(0, 45) then
                m.ReloadCurrentWeapon()
            end
        end
    end)
end)

local function equipWeaponExtra(ped, weapon, invItemExtra)
    local weaponHash = weapon.hash

    if invItemExtra.tintIdx then
        SetPedWeaponTintIndex(ped, weaponHash, invItemExtra.tintIdx)
    end

    local weaponComponents, weaponComponentsLen = m.GetInventoryItemExtraWeaponComponents(weapon, invItemExtra)

    for i = 1, weaponComponentsLen do
        local weaponComponent = weaponComponents[i]
        local componentType = GetWeaponComponentTypeModel(weaponComponent.hash)
        local freeModel = GAME.RequestModel(componentType)
        GiveWeaponComponentToPed(ped, weaponHash, weaponComponent.hash)
        freeModel()
    end

    if weapon.group ~= 'group_thrown' then
        local maxClipAmmo = GetMaxAmmoInClip(ped, weaponHash, true)
        maxClipAmmo = maxClipAmmo == 0 and 1500 --[[weapon_minigun]] or maxClipAmmo

        local ammo = invItemExtra.ammo or 0
        ammo = ammo > maxClipAmmo and maxClipAmmo or ammo

        SetPedAmmo(ped, weaponHash, ammo)
        SetAmmoInClip(ped, weaponHash, ammo)
    elseif weapon.name == 'weapon_fireextinguisher' then
        SetPedAmmo(ped, weaponHash, invItemExtra.ammo or 0)
    end
end

m:OnNet('equip', function(weaponName, weaponUniqueId)
    local weapon = m.GetWeapon(weaponName)
    local weaponHash = weapon.hash

    local signedWeaponHash = normalizeHash(weaponHash)
    local weaponExtraData = getWeaponExtraInfo(signedWeaponHash)

    if weaponExtraData?.safezoneAllowed then
        environment.AuthorizeWeaponInSafezone(signedWeaponHash)
    else
        if environment.IsInSafezone() then
            GAME.Notification('~r~Vous ne pouvez pas équiper d\'arme en SafeZone')
            m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_SAFEZONE`)
            return
        end
    end

    if CPlayer.GetResetFlag(E.PlayerResetFlags.BlockWeaponEquipment) then
        m:EmitServer('unequipped', weaponName, weaponUniqueId, `REASON_UNKNOWN`)
        GAME.Notification('Vous ~r~ne pouvez pas~s~ équiper d\'arme pour le moment.')
        return
    end

    local requestId = m.ActiveWeaponChangeRequestIID:NextId()

    local invItemIdx, invItem = inventoryMod.GetInventoryItem(weaponName, weaponUniqueId)
    local extra = invItemIdx ~= -1 and invItem.extra or nil

    local oldActiveWeapon = m.activeWeapon
    m.activeWeapon = { name = weaponName, uid = weaponUniqueId, lock = true, item = invItem }

    local oldWeapon = oldActiveWeapon and m.GetWeapon(oldActiveWeapon.name) or nil

    m.PlayWeaponAnim(oldWeapon?.hash or `weapon_unarmed`, weaponHash, function()
        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return false
        end

        if oldWeapon then
            local PlayerPed = CPlayer().Ped
            SetCurrentPedWeapon(PlayerPed, `weapon_unarmed`, true)
            RemoveWeaponFromPed(PlayerPed, oldWeapon.hash)
        end

        local weaponOnBackNameChoice, weaponOnBackUniqueIdChoice = m.GetWeaponOnBackChoice()
        if
            (weaponOnBackNameChoice == weaponName and weaponOnBackUniqueIdChoice == weaponUniqueId) or
            (oldActiveWeapon and weaponOnBackNameChoice == oldActiveWeapon.name and weaponOnBackUniqueIdChoice == oldActiveWeapon.uid)
        then
            m:EmitServer('refreshWeaponOnBack')
        end

        return true
    end, function()
        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return
        end

        local PlayerPed = CPlayer().Ped

        RemoveAllPedWeapons(PlayerPed, true)
        SetPedAmmo(PlayerPed, weaponHash, 0)

        local freeWeaponAsset = GAME.RequestWeaponAsset(weaponHash)
        GiveWeaponToPed(PlayerPed, weaponHash, weapon.group == 'group_thrown' and 1 or 0, false, true)
        freeWeaponAsset()

        --Wait(100) -- needed otherwise weapon ammo in clip is not set

        if extra then
            equipWeaponExtra(PlayerPed, weapon, extra)
        end

        SetCurrentPedWeapon(PlayerPed, weaponHash, false)

        local uWeaponHash = ujoaat(weaponHash)
        while ujoaat(CPlayer().Weapon) ~= uWeaponHash do
            Wait(0)
        end

        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId or not m.activeWeapon then
            return
        end

        m.activeWeapon.lock = false
        SEED.Emit('weaponEquipped', weaponName, weaponHash, weaponUniqueId)
    end)
end)

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then return end

    inventory:on('item:extraUpdated', function(invItem, key, values)
        if invItem.category ~= 'weapon' then return end

        local weapon = m.GetWeapon(invItem.name)
        if not weapon then return end

        if key == 'tintIdx' then
            local PlayerWeapon = CPlayer().Weapon
            if not m.IsWeaponItemActive(PlayerWeapon, invItem.name, invItem.uniqueId) then
                return
            end

            SetPedWeaponTintIndex(CPlayer().Ped, PlayerWeapon, values.new or 0)
            return
        end

        if string.sub(key, 1, 3) ~= 'cs:' then return end

        local PlayerWeapon = CPlayer().Weapon
        if not m.IsWeaponItemActive(PlayerWeapon, invItem.name, invItem.uniqueId) then
            return
        end

        local componentName = string.sub(key, 4)
        local weaponComponent = weapon:GetComponent(componentName)
        if not weaponComponent then
            return
        end

        if values.new then
            local componentType = GetWeaponComponentTypeModel(weaponComponent.hash)
            local freeModel = GAME.RequestModel(componentType)
            GiveWeaponComponentToPed(CPlayer().Ped, PlayerWeapon, weaponComponent.hash)
            freeModel()
        else
            RemoveWeaponComponentFromPed(CPlayer().Ped, PlayerWeapon, weaponComponent.hash)
        end
    end)
end)

m:OnNet('reload', function(weaponName, weaponUniqueId, clipName)
    local PlayerWeapon = CPlayer().Weapon
    if not m.IsWeaponItemActive(PlayerWeapon, weaponName, weaponUniqueId, true) then
        return
    end

    local clipCfg = GlobalCFG.WeaponsClips[clipName]
    if not clipCfg then
        return
    end

    local PlayerPed = CPlayer().Ped
    local clipSize = GetMaxAmmoInClip(PlayerPed, PlayerWeapon, false)
    m:EmitServer('ammoUpdated', weaponName, weaponUniqueId, clipSize)
    m.ammoUpdateQueue[('%s|%s'):format(weaponName, weaponUniqueId)] = nil

    if m.activeWeapon and m.activeWeapon.item and m.activeWeapon.item.extra then
        m.activeWeapon.item.extra.ammo = clipSize
    end

    SetAmmoInClip(PlayerPed, PlayerWeapon, 0)
    SetPedAmmo(PlayerPed, PlayerWeapon, clipSize)
    MakePedReload(PlayerPed)
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end

    local weaponOnBackNameChoice, weaponOnBackUniqueIdChoice = m.GetWeaponOnBackChoice()

    if weaponOnBackNameChoice and weaponOnBackUniqueIdChoice then
        m:EmitServer('weaponOnBackChoice', weaponOnBackNameChoice, weaponOnBackUniqueIdChoice)
    end
end)

inventoryMod:On('item:addingActionsHook', function(invItem, item, actionAdded)
    if invItem.category ~= 'weapon' then
        return
    end

    local compatibleWeaponGroups = {
        --[`GROUP_HEAVY`] = true,
        --[`GROUP_MG`] = true,
        [`GROUP_SMG`] = true,
        [`GROUP_RIFLE`] = true,
        [`GROUP_SHOTGUN`] = true,
        [`GROUP_SNIPER`] = true
    }

    local weapon = m.GetWeapon(invItem.name)
    if not weapon or not compatibleWeaponGroups[GetWeapontypeGroup(weapon.hash)] then
        return
    end

    actionAdded('weapon_on_back', 'Dans le dos (Activer/Désactiver)', { icon = 'fa-solid fa-briefcase-arrow-right' }, function(_, _)
        local weaponOnBackNameKvpKey = CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:name')
        local weaponOnBackUniqueIdKvpKey = CPlayer.GetCharacterExclusiveKvpKey('weapon_on_back:unique_id')

        local weaponOnBackNameChoice = GetResourceKvpString(weaponOnBackNameKvpKey)
        local weaponOnBackUniqueIdChoice = GetResourceKvpString(weaponOnBackUniqueIdKvpKey)

        if weaponOnBackNameChoice == invItem.name and weaponOnBackUniqueIdChoice == invItem.uniqueId then
            DeleteResourceKvp(weaponOnBackNameKvpKey)
            DeleteResourceKvp(weaponOnBackUniqueIdKvpKey)
            m:EmitServer('weaponOnBackChoice', nil, nil)
        else
            SetResourceKvp(weaponOnBackNameKvpKey, invItem.name)
            SetResourceKvp(weaponOnBackUniqueIdKvpKey, invItem.uniqueId)
            m:EmitServer('weaponOnBackChoice', invItem.name, invItem.uniqueId)
        end
    end)
end)

function m.IsClipFull(weaponName, weaponUniqueId)
    local PlayerWeapon = CPlayer().Weapon
    if not m.IsWeaponItemActive(PlayerWeapon, weaponName, weaponUniqueId, true) then
        return false, false
    end

    local PlayerPed = CPlayer().Ped
    local clipSize = GetMaxAmmoInClip(PlayerPed, PlayerWeapon, false)

    -- Weapon needs to be visible in hand for native to works
    local hasWeapon = GetCurrentPedWeapon(PlayerPed, false)
    if not hasWeapon then
        SetPedCurrentWeaponVisible(PlayerPed, true, false, false, false)
    end

    local success, ammoInClip = GetAmmoInClip(PlayerPed, PlayerWeapon)

    if not hasWeapon then
        SetPedCurrentWeaponVisible(PlayerPed, false, false, false, false)
    end

    if not success then
        return false, IsPedReloading(PlayerPed)
    end

    return ammoInClip >= clipSize, IsPedReloading(PlayerPed)
end

m:OnNet('isClipFull', function(weaponName, weaponUniqueId)
    m:EmitServer('isClipFull:result', m.IsClipFull(weaponName, weaponUniqueId))
end)

local function weaponAmmoTick(playerPed, playerWeapon)
    local playerWeaponAmmo = GetAmmoInPedWeapon(playerPed, playerWeapon)

    local clipSize = GetMaxAmmoInClip(playerPed, playerWeapon, false)
    local ammo = m.activeWeapon.item.extra.ammo > clipSize and clipSize or m.activeWeapon.item.extra.ammo

    if playerWeaponAmmo == ammo then
        return
    end

    m.activeWeapon.item.extra.ammo = playerWeaponAmmo
    local weaponId = ('%s|%s'):format(m.activeWeapon.name, m.activeWeapon.uid)

    if not m.ammoUpdateQueue[weaponId] then
        m.ammoUpdateQueue[weaponId] = { ammo = playerWeaponAmmo, gt = GetGameTimer() }
        return
    end

    local ammoUQ = m.ammoUpdateQueue[weaponId]
    if ammoUQ.ammo == playerWeaponAmmo then
        return
    end

    ammoUQ.ammo = playerWeaponAmmo
    ammoUQ.gt = GetGameTimer()
end

local isRestitutePlayerWeaponRunning = nil
local function restitutePlayerWeapon(weapon, vehicle)
    local function onPlayerExitedVehicle(vehicleExited)
        if vehicleExited ~= vehicle then
            return
        end

        local invItemIdx, invItem = inventoryMod.GetInventoryItem(weapon.name, weapon.uid)
        if invItemIdx and invItem then
            local weaponUid = ('%s.%s'):format(weapon.name, weapon.uid)
            inventoryMod.RunInventoryItemAction(CPlayer.GetCharacterInventory(), invItem, weaponUid, 'use')
        end
    end

    isRestitutePlayerWeaponRunning = onPlayerExitedVehicle
    SEED.Once('playerExitedVehicle', onPlayerExitedVehicle)
end

function m.ActiveWeaponTick()
    local PlayerPed = CPlayer().Ped
    local PlayerWeapon = CPlayer().Weapon
    local weapon = m.GetWeapon(m.activeWeapon.name)

    if isRestitutePlayerWeaponRunning then
        SEED.RemoveListener('playerExitedVehicle', isRestitutePlayerWeaponRunning)
        isRestitutePlayerWeaponRunning = nil
    end

    if ujoaat(PlayerWeapon) ~= ujoaat(weapon.hash) then
        if m.activeWeapon.lock then
            return
        end

        if CHECK_SERVER(eServerType.HURRICANE) then
            if IsPedInAnyVehicle(PlayerPed, true) then
                restitutePlayerWeapon(m.activeWeapon, GetVehiclePedIsIn(PlayerPed, false))
            end
        end

        local oldActiveWeapon = m.activeWeapon
        m.UnequipWeapon(oldActiveWeapon.name)
        m:EmitServer('unequipped', oldActiveWeapon.name, oldActiveWeapon.uid, `REASON_UNKNOWN`)
        return
    end

    if weapon.group == 'group_thrown' then
        if GetAmmoInPedWeapon(PlayerPed, PlayerWeapon) > 0 then
            return
        end

        m:EmitServer('tryThrown', m.activeWeapon.name, m.activeWeapon.uid)
        m.activeWeapon = nil
        return
    end

    if PlayerWeapon == `weapon_petrolcan` then
        petrolCanEquippedTick()
    end

    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]
    if weaponGroupCfg.noAmmo or not weapon.ammo then
        return
    end

    if not IsPedShooting(PlayerPed) then
        return
    end

    weaponAmmoTick(PlayerPed, PlayerWeapon)
end

if CFG.AllowDriveBy then
    SEED.On("playerEnteredVehicle", function(vehicle)
        TriggerEvent("ENDA.enteredVehicle", vehicle)
    end)

    SEED.On("playerExitedVehicle", function()
        TriggerEvent("ENDA.exitedVehicle")
    end)
else
    m:OnStart(function()
        SetPlayerCanDoDriveBy(CPlayer().ID, false)
    end)
end
