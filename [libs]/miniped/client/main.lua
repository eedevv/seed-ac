--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CMiniped : Module
local m = iAm('miniped')

local glm = require('glm')

local minipeds = {}

local normalizedX, normalizedY = 0.5, 0.5
local depth = 1.0
local scale = 0.25

-- Smoothing configuration
local SMOOTHING_SPEED = 20.0         -- Smoothing convergence speed (higher = more responsive)
local FRAME_RATE_MULTIPLIER = 20.0    -- Multiplier for frame rate independent calculations
local POSITION_DEAD_ZONE = 0.0001     -- Minimum position change to trigger update

--- Calculate frame-rate independent smoothing factor using exponential decay
--- This ensures consistent behavior regardless of frame rate
---@param speed number convergence speed (higher = faster)
---@param dt number delta time in seconds
---@return number smoothing factor (0-1)
local function calcSmoothingFactor(speed, dt)
    -- Exponential decay formula: 1 - e^(-speed * dt)
    -- At 60 FPS (dt ≈ 0.0167), speed=15 gives factor ≈ 0.22
    -- At 30 FPS (dt ≈ 0.0333), speed=15 gives factor ≈ 0.39
    -- This ensures the same visual smoothing regardless of frame rate
    return 1.0 - math.exp(-speed * dt)
end

-- Camera state
local prevCamAt = nil
local camVelocity = vec3(0)
local smoothedCamVelocity = vec3(0)

--- Lerp between two vectors
---@param a vector3
---@param b vector3
---@param t number blend factor (0 = a, 1 = b)
---@return vector3
local function lerpVec3(a, b, t)
    return vec3(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t
    )
end

--- Calculate squared distance between two vectors (faster than distance)
---@param a vector3
---@param b vector3
---@return number
local function distSq(a, b)
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    return dx * dx + dy * dy + dz * dz
end

--- Update camera prediction state with smoothing
local function updateCameraPrediction()
    local camAt = GetFinalRenderedCamCoord()
    local dt = GetFrameTime() * FRAME_RATE_MULTIPLIER
    if dt <= 0 then dt = 1 / 60 end

    if prevCamAt then
        -- Calculate raw velocity (position delta this frame)
        local rawVelocity = camAt - prevCamAt

        -- Smooth the velocity using frame-rate independent EMA
        local velocitySmoothFactor = calcSmoothingFactor(SMOOTHING_SPEED, dt)
        smoothedCamVelocity = lerpVec3(smoothedCamVelocity, rawVelocity, velocitySmoothFactor)
        camVelocity = smoothedCamVelocity
    end

    prevCamAt = camAt
end

--- Build rotation matrix from euler angles using glm (YXZ order, matches GTA)
---@param rotation vector3 euler angles in degrees
---@return vector3 forward
---@return vector3 right  
---@return vector3 up
local function eulersToMatrix(rotation)
    -- Convert to radians
    local pitch = glm.rad(rotation.x)
    local roll = glm.rad(rotation.y)
    local yaw = glm.rad(rotation.z)

    -- Build rotation matrix using YXZ order (GTA's convention)
    -- This is equivalent to: Rz(yaw) * Rx(pitch) * Ry(roll)
    local rotY = glm.rotate(mat4x4(1.0), yaw, vec3(0, 0, 1))   -- Yaw around Z
    local rotX = glm.rotate(mat4x4(1.0), pitch, vec3(1, 0, 0)) -- Pitch around X
    local rotR = glm.rotate(mat4x4(1.0), roll, vec3(0, 1, 0))  -- Roll around Y

    local rotMatrix = rotY * rotX * rotR

    -- Extract basis vectors (columns of the rotation matrix)
    -- In GTA: column 0 = right, column 1 = forward, column 2 = up
    local right = vec3(rotMatrix[1].x, rotMatrix[1].y, rotMatrix[1].z)
    local forward = vec3(rotMatrix[2].x, rotMatrix[2].y, rotMatrix[2].z)
    local up = vec3(rotMatrix[3].x, rotMatrix[3].y, rotMatrix[3].z)

    return forward, right, up
end

local function updatePed(ped, miniped)
    local zOffset = miniped.zOffset
    local xOffset = miniped.xOffset

    -- Get frame time for frame-rate independent calculations
    local dt = GetFrameTime() * FRAME_RATE_MULTIPLIER
    if dt <= 0 then dt = 1 / 60 end  -- Fallback to ~60 FPS if invalid

    -- Calculate frame-rate independent smoothing factor
    local smoothingFactor = calcSmoothingFactor(SMOOTHING_SPEED, dt)

    -- Get current camera state using final rendered values
    local camAt = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
    local fov = GetFinalRenderedCamFov()

    -- Predict position only (not rotation - euler prediction causes artifacts)
    local predictedAt = prevCamAt and (camAt + camVelocity) or camAt

    -- Get camera vectors using proper glm rotation matrix
    local camForward, camRight, camUp = eulersToMatrix(camRot)

    -- Convert FOV to radians and calculate projection scale
    local fovRad = math.rad(fov)
    local tanHalfFov = math.tan(fovRad * 0.5)

    -- Calculate offset from center (normalized coords: 0.5, 0.5 = center)
    -- Convert from [0,1] to [-1,1] range
    local offsetX = (normalizedX - 0.5) * 2.0
    local offsetY = (normalizedY - 0.5) * 2.0

    -- Calculate world-space offsets at the given depth
    local aspectRatio = GetAspectRatio(false)
    local worldOffsetX = offsetX * depth * tanHalfFov * aspectRatio
    local worldOffsetY = offsetY * depth * tanHalfFov

    -- Calculate target position
    local targetAt = predictedAt
        + (camForward * depth)
        + (camRight * worldOffsetX)
        + (camRight * xOffset)
        - (camUp * worldOffsetY)
    targetAt = vec3(targetAt.x, targetAt.y, targetAt.z + zOffset)

    -- Initialize smoothed position if not set
    if not miniped.smoothedAt then
        miniped.smoothedAt = targetAt
        miniped.lastForward = camForward
        miniped.lastRight = camRight
        miniped.lastUp = camUp
    end

    -- Apply frame-rate independent exponential smoothing to position
    local smoothedAt = lerpVec3(miniped.smoothedAt, targetAt, smoothingFactor)

    -- Dead zone check - skip tiny updates that cause micro-jitter
    local deltaDistSq = distSq(miniped.smoothedAt, smoothedAt)
    if deltaDistSq < POSITION_DEAD_ZONE * POSITION_DEAD_ZONE then
        smoothedAt = miniped.smoothedAt  -- Keep previous position
    end

    -- Store for next frame
    miniped.smoothedAt = smoothedAt

    -- Smooth the rotation vectors as well (frame-rate independent)
    local smoothedForward = lerpVec3(miniped.lastForward, camForward, smoothingFactor)
    local smoothedRight = lerpVec3(miniped.lastRight, camRight, smoothingFactor)
    local smoothedUp = lerpVec3(miniped.lastUp, camUp, smoothingFactor)

    miniped.lastForward = smoothedForward
    miniped.lastRight = smoothedRight
    miniped.lastUp = smoothedUp

    -- Build scaled matrix
    -- Negate both forward AND right to rotate 180° while preserving winding order
    local scaledForward = smoothedForward * -scale
    local scaledRight = smoothedRight * -scale
    local scaledUp = smoothedUp * scale

    -- Calculate velocity using delta time for frame-rate independence
    -- velocity = distance / time gives us units per second
    local currentPos = GetEntityCoords(ped)
    local deltaPos = smoothedAt - currentPos
    local velocityToTarget = vec3(deltaPos.x / dt, deltaPos.y / dt, deltaPos.z / dt)

    SetEntityMatrix(ped,
        scaledForward.x, scaledForward.y, scaledForward.z,
        scaledRight.x, scaledRight.y, scaledRight.z,
        scaledUp.x, scaledUp.y, scaledUp.z,
        smoothedAt.x, smoothedAt.y, smoothedAt.z
    )

    -- Set velocity toward target position for smooth interpolation
    SetEntityVelocity(ped, velocityToTarget.x, velocityToTarget.y, velocityToTarget.z)

    ForcePedMotionState(ped, `MOTIONSTATE_NONE`, true, 1, true)
    SetEntityAngularVelocity(ped, 0.0, 0.0, 0.0)
    SetPedCapsule(ped, 0.001)
end

m:Thread(function()
    while true do
        -- Update prediction state once per frame (before updating any peds)
        updateCameraPrediction()

        for ped, miniped in pairs(minipeds) do
            if DoesEntityExist(ped) then
                updatePed(ped, miniped)
            else
                minipeds[ped] = nil
            end
        end

        Wait(0)
    end
end)

function m.Create(zOffset, xOffset)
    local playerPed = CPlayer().Ped
    local ped = GAME.SpawnPed(GetEntityModel(playerPed), CPlayer().Coords + vec3(0.0, 0.0, 50.0), 0.0, false, true)

    SetEntityCollision(ped, false, false)
    SetEntityCompletelyDisableCollision(ped, false, false)
    SetPedAoBlobRendering(ped, false)
    SetEntityInvincible(ped, true)
    ClonePedToTarget(playerPed, ped)
    SetEntityCanBeDamaged(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, true)

    minipeds[ped] = { zOffset = zOffset or 0.0, xOffset = xOffset or 0.0 }

    return ped
end

---@param pedId number
function m.Refresh(pedId)
    if minipeds[pedId] and DoesEntityExist(pedId) then
        ClonePedToTarget(CPlayer().Ped, pedId)
    end
end

---@param pedId number
---@param cameraIdx number
function m.SetCamera(pedId, cameraIdx)
    if not minipeds[pedId] then
        return
    end

    if cameraIdx == 1 then
        normalizedX, normalizedY = 0.5, 1.6
        depth = 2.0
    elseif cameraIdx == 2 then
        normalizedX, normalizedY = 0.5, 0.98
        depth = 2.5
    elseif cameraIdx == 3 then
        normalizedX, normalizedY = 0.5, 0.78
        depth = 2.5
    end
end