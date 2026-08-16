--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('guide-paths')

local loadedGuidePaths = { }

function m.LoadGuidePath(pathName)
    if loadedGuidePaths[pathName] then
        return true
    end

    local filePath = ("%s/data/%s.json"):format(m:GetPath(), pathName)
    local pathData = Utils.LoadJsonFile(CURRENT_RESOURCE, filePath)
    if pathData then
        loadedGuidePaths[pathName] = pathData
        return true
    end

    IO.Error(("Failed to load path '%s' (does'nt exists)"):format(pathName))
    return false
end

function m.IsGuidePathLoaded(pathName)
    return loadedGuidePaths[pathName] ~= nil
end

function m.UnloadGuidePath(pathName)
    loadedGuidePaths[pathName] = nil
    collectgarbage("collect")
end

function m.RenderGuidePath(pathName, onFinishCb, unloadAfterFinish)
    if not m.LoadGuidePath(pathName) then
        IO.Error(("Failed to render path '%s' (unable to load)"):format(pathName))
    end

    m.currentGuidePathData = loadedGuidePaths[pathName]

    if unloadAfterFinish then
        m.currentGuidePathFinishCb = function()
            onFinishCb()
            m.UnloadGuidePath(pathName)
        end

        return
    end

    m.currentGuidePathFinishCb = onFinishCb
end

function m.HideCurrentGuidePath()
    m.currentGuidePathData = nil
end