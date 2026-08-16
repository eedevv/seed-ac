--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHAudio : Module
local m = iAm('audio')
---@class CFGAudio
local CFG = {}

CFG.SoundMinDistance = 30.0

m:CFG(CFG)