--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHEnvironment : Module
local m = iAm('environment')

---@type SHGovTerritories
local govTerritories = Modules.Get('gov-territories')

m:LoadConfigs({
    GovTerritory = govTerritories.GovTerritory
})