--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

math.randomseed(GetCloudTimeAsInt())
math.random()
math.random()
math.random()

--[[ INIT ]]--
SEED = SEED or {}

---@class ClassesTableClient : ClassesTableShared
SEED.Classes = SEED.Classes or {}

SEED.Frames = {}
SEED.Frames.Ready = false
SEED.Frames.List = {}
SEED.Frames.FocusOrder = {}

SEED.Global = SEED.Global or {}
SEED.Global.ModulesStarted = false
SEED.Global.SwitchFinished = false
SEED.Global.IsFirstSpawn = true

SEED.Enums = SEED.Enums or {}

RegisterRawNuiCallback('nui:ready', function(requestData, cb)
    if SEED.Frames.Ready then
        IO.Warn('nui:ready callback called but NUI is already ready')
        cb({ body = 'ok' })
        return
    end

    SEED.Frames.Ready = true
    cb({ body = 'ok' })
end)
