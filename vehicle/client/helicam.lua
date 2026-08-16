--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CVehicle : SHVehicle
local m = iAm("vehicle")

if not IS_GTA5 then
    return
end

local fovMax = 80.0
local fovMin = 10.0
local zoomSpeed = 2.0
local speedLR = 3.0
local speedUD = 3.0

local helicam = false
local spotlightState = false
local fov = (fovMax + fovMin) * 0.5
local visionState = 0

local vehicleDetected = nil
local lockedOnVehicle = nil

local THERMAL_VISION = not CHECK_SERVER(eServerType.HURRICANE)

local function changeVision()
    if visionState == 0 then
        SetNightvision(true)
        SetSeethrough(false)
        visionState = 1
        return
    end

    if visionState == 1 and THERMAL_VISION then
        SetNightvision(false)
        SetSeethrough(true)
        visionState = 2
        return
    end

    SetNightvision(false)
    SetSeethrough(false)
    visionState = 0
end

local function hideHudElementsThisFrame()
    HideHelpTextThisFrame()
    HideHudAndRadarThisFrame()
    HideHudComponentThisFrame(19) -- weapon wheel
    HideHudComponentThisFrame(1) -- Wanted Stars
    HideHudComponentThisFrame(2) -- Weapon icon
    HideHudComponentThisFrame(3) -- Cash
    HideHudComponentThisFrame(4) -- MP CASH
    HideHudComponentThisFrame(13) -- Cash Change
    HideHudComponentThisFrame(11) -- Floating Help Text
    HideHudComponentThisFrame(12) -- more floating help text
    HideHudComponentThisFrame(15) -- Subtitle Text
    HideHudComponentThisFrame(18) -- Game Stream
end

local function checkInputRotation(cam, zoomValue)
    local rightAxisX = GetDisabledControlNormal(0, 220)
    local rightAxisY = GetDisabledControlNormal(0, 221)

    if rightAxisX == 0.0 and rightAxisY == 0.0 then
        return
    end

    local camRot = GetCamRot(cam, rageE.EulerRotOrder.YXZ)

    local newZ = camRot.z + rightAxisX * -1.0 * (speedUD) * (zoomValue + 0.1)
    local newX = math.max(math.min(20.0, camRot.x + rightAxisY * -1.0 * speedLR * (zoomValue + 0.1)), -89.5)
    SetCamRot(cam, newX, 0.0, newZ, rageE.EulerRotOrder.YXZ)
end

local function handleZoom(cam)
    if IsControlJustPressed(0, 241) then
        fov = math.max(fov - zoomSpeed, fovMin)
    end

    if IsControlJustPressed(0, 242) then
        fov = math.min(fov + zoomSpeed, fovMax)
    end

    local currentFov = GetCamFov(cam)
    if math.abs(fov - currentFov) < 0.1 then
        fov = currentFov
    end

    SetCamFov(cam, currentFov + (fov - currentFov) * 0.05)
end

local function getVehicleInView(cam)
    local camCoords = GetCamCoord(cam)
    local _, forwardVector, _, _ = GetCamMatrix(cam)
    local finalCoords = camCoords + (forwardVector * 200.0)
    local shapeTestHandle = StartShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, finalCoords.x, finalCoords.y, finalCoords.z, 2, CPlayer().Vehicle, 0)

    local shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
    while shapeTestStatus ~= 0 and shapeTestStatus ~= 2 do
        Wait(0)
        shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    return (shapeTestStatus == 2 and hit) and entityHit or 0
end

m:OnStart(function()

    m:Thread(function()
        local helicoptersInfo = {
            [`polmav`] = `LSPD`,
            [`polmav_killer`] = `LSPD`,
            [`newsmav`] = `NEWS`,
            [`mavericksasp`] = `SASP`
        }

        while true do
            Wait(0)

            if not CPlayer().InVehicle then
                goto continue
            end

            local PlayerVehicle = CPlayer().Vehicle
            local vehModel = GetEntityModel(PlayerVehicle)

            local helicopterInfo = helicoptersInfo[vehModel]
            if not helicopterInfo then
                goto continue
            end

            if GetEntityHeightAboveGround(PlayerVehicle) > 1.5 then
                if IsControlJustPressed(0, 51) then
                    PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                    helicam = true
                end

                if IsControlJustPressed(0, 154) then
                    local PlayerPed = CPlayer().Ped

                    if GetPedInVehicleSeat(PlayerVehicle, 1) == PlayerPed or GetPedInVehicleSeat(PlayerVehicle, 2) == PlayerPed then
                        PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                        TaskRappelFromHeli(PlayerPed, 10.0)
                    else
                        GAME.Notification("~r~Impossible d'effectuer un rappel depuis ce siège")
                        PlaySoundFrontend(-1, "5_Second_Timer", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", false)
                    end
                end
            end

            if IsControlJustPressed(0, 183) and CPlayer().IsDriver then
                spotlightState = not spotlightState
                m:EmitServer("spotlight", spotlightState)
                -- TODO: Sync with state bags
                SetVehicleSearchlight(CPlayer().Vehicle, spotlightState, false)
                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
            end

            if helicam then
                SetTimecycleModifier("heliGunCam")
                SetTimecycleModifierStrength(0.3)

                local scaleform = RequestScaleformMovie("HELI_CAM")
                while not HasScaleformMovieLoaded(scaleform) do
                    Wait(0)
                end

                local cam = GAME.CreateCam("DEFAULT_SCRIPTED_FLY_CAMERA", true)

                AttachCamToEntity(cam, PlayerVehicle, 0.0, 0.0, -1.5, true)
                SetCamRot(cam, 0.0, 0.0, GetEntityPhysicsHeading(PlayerVehicle))
                SetCamFov(cam, fov)
                RenderScriptCams(true, false, 0, true, false)

                BeginScaleformMovieMethod(scaleform, "SET_CAM_LOGO")
                ScaleformMovieMethodAddParamInt(helicopterInfo == `LSPD` and 1 or 0) -- 0 for nothing, 1 for LSPD logo
                EndScaleformMovieMethod()

                m:ThreadNow(function()
                    while helicam do
                        Wait(500)

                        if not lockedOnVehicle then
                            local _vehicleDetected = getVehicleInView(cam)

                            if _vehicleDetected > 0 then
                                vehicleDetected = _vehicleDetected
                            else
                                vehicleDetected = nil
                            end
                        end
                    end
                end)

                while helicam and not CPlayer().Dead and CPlayer().Vehicle == PlayerVehicle and GetEntityHeightAboveGround(PlayerVehicle) > 1.5 do
                    local zoomValue = 1.0

                    if IsControlJustPressed(0, 51) then
                        PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                        helicam = false
                    end

                    if helicopterInfo == `LSPD` and IsControlJustPressed(0, 25) then
                        PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                        changeVision()
                    end

                    if lockedOnVehicle then
                        if DoesEntityExist(lockedOnVehicle) then
                            PointCamAtEntity(cam, lockedOnVehicle, 0.0, 0.0, 0.0, true)
                            GAME.RenderVehicleInfo(lockedOnVehicle)

                            if IsControlJustPressed(0, 22) then
                                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                                StopCamPointing(cam)
                                lockedOnVehicle = nil
                            end
                        else
                            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                            lockedOnVehicle = nil
                        end
                    else
                        zoomValue = (1.0 / (fovMax - fovMin)) * (fov - fovMin)
                        checkInputRotation(cam, zoomValue)

                        if vehicleDetected then
                            GAME.RenderVehicleInfo(vehicleDetected)

                            if IsControlJustPressed(0, 22) then
                                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", false)
                                lockedOnVehicle = vehicleDetected
                                vehicleDetected = nil
                            end
                        end
                    end

                    handleZoom(cam)
                    hideHudElementsThisFrame()

                    BeginScaleformMovieMethod(scaleform, "SET_ALT_FOV_HEADING")
                    ScaleformMovieMethodAddParamFloat(GetEntityCoords(PlayerVehicle).z, false)
                    ScaleformMovieMethodAddParamFloat(zoomValue)
                    ScaleformMovieMethodAddParamFloat(GetCamRot(cam, rageE.EulerRotOrder.YXZ).z)
                    EndScaleformMovieMethod()

                    DrawScaleformMovieFullscreen(scaleform, 255, 255, 255, 255)

                    Wait(0)
                end

                helicam = false
                ClearTimecycleModifier()
                fov = (fovMax + fovMin) * 0.5
                RenderScriptCams(false, false, 0, true, false)
                SetScaleformMovieAsNoLongerNeeded(scaleform)
                GAME.DestroyCam(cam, false)
                SetNightvision(false)
                SetSeethrough(false)
            end

            ::continue::
        end
    end)

end)