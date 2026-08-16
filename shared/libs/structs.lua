--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Structs Class ]]--
Structs = {}
local __instance = {
    __index = Structs,
    __type = "Structs"
} -- Metatable for instances

function Structs.New(structName)
    local self = setmetatable({}, __instance)

    if not Structs[structName] then
        return
    end

    self.name = structName
    self.view = DataView.ArrayBuffer(Structs[self.name].size)

    return self
end

function Structs:Buffer()
    return self.view:Buffer()
end

function Structs:Parse()
    local result = { }

    for varName, varData in pairs(Structs[self.name].struct) do
        local _, endPos = string.find(varData[1], "Fixed")

        if DataView.Types[varData[1]] or (endPos and DataView.FixedTypes[string.sub(varData[1], endPos + 1)]) then
            result[varName] = self.view["Get" .. varData[1]](self.view, table.unpack(varData, 2))
        end
    end

    return result
end

if IS_GTA5 then
    Structs.PedHeadBlendData = {
        size = 72,
        struct = {
            shapeFirst = { "Int32", 0 },
            shapeSecond = { "Int32", 8 },
            shapeThird = { "Int32", 16 },
            skinFirst = { "Int32", 24 },
            skinSecond = { "Int32", 32 },
            skinThird = { "Int32", 40 },
            shapeMix = { "Float32", 48 },
            skinMix = { "Float32", 56 },
            thirdMix = { "Float32", 64 }
        }
    }

    Structs.ShopWeaponData = {
        size = 312,
        struct = {
            lockHash = { "Uint32", 0 },
            nameHash = { "Uint32", 8 },
            id = { "Uint32", 16 },
            cost = { "Int32", 24 },
            ammoCost = { "Int32", 32 },
            ammo = { "Uint32", 40 },
            defaultClipSize = { "Int32", 48 },
            label = { "String", 56, 64 },
            descLabel = { "String", 120, 64 },
            ttLabel = { "String", 184, 64 },
            uppercaseLabel = { "String", 248, 64 }
        }
    }

    Structs.ShopWeaponComponentData = {
        size = 176,
        struct = {
            modType = { "Uint32", 0 },
            isDefault = { "Int32", 8 },
            lockHash = { "Uint32", 16 },
            nameHash = { "Uint32", 24 },
            id = { "Int32", 32 },
            cost = { "Int32", 40 },
            label = { "String", 48, 64 },
            descLabel = { "String", 112, 64 }
        }
    }

    Structs.ShopPedComponent = {
        size = 136,
        struct = {
            lockHash = { "Uint32", 0 },
            hash = { "Uint32", 8 },
            locate = { "Int32", 16 }, -- <locate value="..." /> in clothing data
            drawable = { "Int32", 24 },
            texture = { "Int32", 32 },
            cost = { "Int32", 40 },
            componentType = { "Int32", 48 },
            shopEnum = { "Int32", 56 },
            character = { "Int32", 64 },
            textLabel = { "String", 72, 64 }
        }
    }

    Structs.TattooShopItem = {
        size = 120,
        struct = {
            lockHash = { "Uint32", 0 },
            id = { "Int32", 8 },
            collection = { "Uint32", 16 },
            preset = { "Uint32", 24 },
            cost = { "Int32", 32 },
            facing = { "Int32", 40 },
            updateGroup = { "Int32", 48 },
            label = { "String", 56, 64 }
        }
    }
elseif IS_RDR3 then
    -- made to ease addition of new event structs from https://github.com/femga/rdr3_discoveries/tree/master/AI/EVENTS
    local function addEventStruct(name, size, struct)
        local hash = nil

        if type(name) == 'string' then
            hash = GetHashKey(name)
        else
            hash = name
            name = tostring(hash)
        end

        local _struct = {}

        for varName, varData in pairs(struct) do
            _struct[varName] = { varData[1], varData[2] * 8 }
        end

        local structName = ('GameEvent_%i'):format(hash)
        Structs[structName] = {
            name = name,
            size = size * 8,
            struct = _struct
        }
    end

    addEventStruct('EVENT_ENTITY_DAMAGED', 9, {
        victimId = { "Int32", 0 },
        culpritId = { "Int32", 1 },
        weaponHash = { "Int32", 2 },
        ammoHash = { "Int32", 3 },
        damage = { "Float32", 4 },
        --unk = { "Int32", 5 },
        coordsX = { "Float32", 6 },
        coordsY = { "Float32", 7 },
        coordsZ = { "Float32", 8 }
    })

    addEventStruct('EVENT_LOOT_COMPLETE', 3, {
        looterId = { "Int32", 0 },
        lootedEntityId = { "Int32", 1 },
        isLootSuccess = { "Int32", 2 }
    })

    addEventStruct('EVENT_NETWORK_DAMAGE_ENTITY', 32, {
        damagedEntityId = { "Int32", 0 },
        weaponHash = { "Int32", 5 },
        victimKilledByStealth = { "Int32", 22 },
        victimKilledByTakedown = { "Int32", 23 },
    })

    --addEventStruct('EVENT_LOOT_PLANT_START', 36, {
    --    looterId = { "Int32", 26 },
    --    lootedId = { "Int32", 27 },
    --    lootedCompositeHashId = { "Int32", 29 },
    --    lootingBehaviorType = { "Int32", 34 },
    --})

    addEventStruct('EVENT_LOOT', 36, {
        looterId = { "Int32", 26 },
        lootedId = { "Int32", 27 },
        lootedEntityModel = { "Int32", 28 },
        lootedCompositeHashId = { "Int32", 29 }
    })
end