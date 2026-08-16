--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHInventory : Module
local CFG <const> = {}

if GAMENAME == 'gta5' then
    CFG.DroppableItemsModelsPlacement = {
        --['drill'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
        ['fishingrod'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
        --['iphone'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
        ['radio'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
    }

    CFG.SearchAnim = { dict = 'missbigscore2aig_7@driver', anim = 'boot_l_loop' }
else
    CFG.SearchAnim = nil
end

Modules.Get('inventory'):CFG(CFG)