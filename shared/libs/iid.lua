--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

IID = {}

local IID_Factory = {}
local __instance = {
    __index = IID_Factory,
    __type = "IID_Factory"
} -- Metatable for instances

function IID.NewFactory(min, max)
    local self = setmetatable({}, __instance)
    self.min = min or 1
    self.max = max or 0xFFFF
    self.idTracker = self.min - 1
    return self
end

function IID_Factory:NextId()
    self.idTracker = self.idTracker < self.max and self.idTracker + 1 or self.min
    return self.idTracker
end