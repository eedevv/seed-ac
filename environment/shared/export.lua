--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHEnvironment : Module
local m = iAm('environment')

m.createdTeleportPoints = {
    tp = {},
    elevator = {}
}

function m.GetTeleportPoint(id)
    for i = 1, #m.createdTeleportPoints.tp do
        if m.createdTeleportPoints.tp[i].id == id then
            return m.createdTeleportPoints.tp[i], i
        end
    end
end

function m.GetElevator(id)
    for i = 1, #m.createdTeleportPoints.elevator do
        if m.createdTeleportPoints.elevator[i].id == id then
            return m.createdTeleportPoints.elevator[i], i
        end
    end
end

local function unloadSavedTeleportPoint(id)
    local pointData, index = m.GetTeleportPoint(id)
    if not pointData then
        return
    end

    if not IS_SERVER then
        m.RemoveZones(pointData.zones)
    end

    table.remove(m.createdTeleportPoints.tp, index)
end

local function unloadSavedElevator(id)
    local pointData, index = m.GetElevator(id)
    if not pointData then
        return
    end

    if not IS_SERVER then
        m.RemoveZones(pointData.zones)
    end

    table.remove(m.createdTeleportPoints.elevator, index)
end

function m.LoadTeleportPoint(pointData)
    local index = #m.createdTeleportPoints.tp + 1
    if not IS_SERVER then
        pointData.zones = m.InitTeleportZone(pointData)
    end

    m.createdTeleportPoints.tp[index] = pointData
end

function m.LoadElevator(pointData)
    local index = #m.createdTeleportPoints.elevator + 1
    if not IS_SERVER then
        pointData.zones = m.InitElevatorZone(pointData)
    end

    m.createdTeleportPoints.elevator[index] = pointData
end

function m.UnloadPoint(pointType, id)
    if pointType == m.TeleportPointTypes.TP then
        unloadSavedTeleportPoint(id)
    else
        unloadSavedElevator(id)
    end
end

function m.LoadPoint(pointType, pointData)
    if pointType == m.TeleportPointTypes.TP then
        m.LoadTeleportPoint(pointData)
    else
        m.LoadElevator(pointData)
    end
end

function m.LoadPoints(pointsData)
    if pointsData.tp then
        for i = 1, #pointsData.tp do
            m.LoadTeleportPoint(pointsData.tp[i])
        end
    end

    if pointsData.elevator then
        for i = 1, #pointsData.elevator do
            m.LoadElevator(pointsData.elevator[i])
        end
    end
end