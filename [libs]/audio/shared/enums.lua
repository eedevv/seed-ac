--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHAudio : Module
local m = iAm("audio")

m.QueueNetActions = {
	CREATE = 1,
	RESUME = 2,
	PAUSE = 3,
	UPDATE = 4,
	DELETE = 5
}

m.SyncTypes = {
	EVENT = 1,
	STATEBAG = 2,
	ZONE = 3,
	SPECIAL = 4
}