--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ INIT ]]--
---@class SEED
SEED = SEED or {}
---@class GTA5
GTA5 = GTA5 or {}
RDR3 = RDR3 or {}

-- Backwards compatibility
---@type SEED | GTA5
GAME = setmetatable({}, {
    __index = function(t, k)
        return SEED[k] or GTA5[k]
    end
})

SEED.CancelledTimeouts = {}

SEED.ResolvedFilePaths = {}
SEED.ReplicatedResolvedFilePaths = {}

---@type ClassesTableShared
SEED.Classes = SEED.Classes or {}

---@type Item[]
SEED.Items = {}
SEED.ItemsBackup = {}

---@type table<string, InventoryItem>
SEED.InvItemsByUniqueId = {}

---@type Blip[]
SEED.Blips = {}
SEED.BlipsByLegendGroup = {}

SEED.Entities = {
    Peds = {},
    Objects = {},
    Vehicles = {}
}

---@type table<string, table>
SEED.Commands = {}

---@type table[]
SEED.CommandsSuggestions = {}

SEED.Global = SEED.Global or {}

SEED.Theme = {}

SEED.Enums = SEED.Enums or {}
SEED.Enums.RAGE = SEED.Enums.RAGE or {}

E = SEED.Enums
rageE = SEED.Enums.RAGE

RESOURCES_METADATAS = {}
RESOURCES_METADATAS_LOADERS = {}

SEED.ResourcesStartOrder = {}

pcall(function()
    SEED.ResourcesStartOrder = exports.underdog:getResourcesStartOrder()
end)
