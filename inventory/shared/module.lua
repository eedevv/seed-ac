--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHInventory : Module
local m = iAm('inventory')

local function unpackItemUid(uid)
    return table.unpack(Utils.String.Split(uid, '.'))
end

local function getDefaultItemModel()
    if IS_RDR3 then
        return `p_package10`
    end

    return `prop_cs_package_01`
end

if IS_GTA5 then
    m.SEARCHING_PLAYER_AS = {
        ADMIN = 1,
        POLICE = 2,
        ILLEGAL = 3,
        CIVILIAN_SECURITY = 4
    }

    if CHECK_SERVER(eServerType.HURRICANE) or MATCH_PROJECT('rp:ninja') then
        m.SEARCHING_PLAYER_AS.CIVILIAN = 5
    end
elseif IS_RDR3 then
    m.SEARCHING_PLAYER_AS = {
        ADMIN = 1,
        CIVILIAN = 2
    }
end

--Expose module
m.UnpackItemUid = unpackItemUid
m.GetDefaultItemModel = getDefaultItemModel