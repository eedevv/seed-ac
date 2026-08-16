--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHQtarget : Module
local CFG = {}

CFG.MaxDistance = 45.0
CFG.Toggle = false
CFG.ScreenEffect = false
CFG.DrawDistance = 10.0
CFG.DrawColor = {255, 255, 255, 255}
CFG.SuccessDrawColor = {98, 135, 236, 255}
CFG.EnableAlpha = true
CFG.EnableOutline = false
CFG.OutlineColor = {255, 255, 255, 255}
CFG.MenuControlKey = 237
CFG.OpenKey = "LMENU"

Modules.Get("qtarget"):CFG(CFG)