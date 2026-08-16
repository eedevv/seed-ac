--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHVehicle : Module
local m = iAm('vehicle')

m.OwnedVehiclePurchaseOrigin = {
    VEHICLE_DEALER = 1,
    IG_SHOP = 2,
    GIVE = 3,
    LUCKY_WHEEL = 4,
}