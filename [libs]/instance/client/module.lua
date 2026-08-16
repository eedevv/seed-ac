--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInstance : Module
local m = iAm("instance")

m.createdInstances = {}

m.instance = nil

local function GetInstance()
    return m.instance
end

-- --Expose module
m.GetInstance = GetInstance