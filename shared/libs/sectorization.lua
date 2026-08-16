--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Sectorization = {}

local math_ceil = math.ceil

local SECTOR_DELTAS_LEN <const> = 8
local SECTOR_DELTAS <const> = { -- from top left to bottom right
    vec2(-1, -1),
    vec2(0, -1),
    vec2(1, -1),

    vec2(-1, 0),
    vec2(1, 0),

    vec2(-1, 1),
    vec2(0, 1),
    vec2(1, 1),
}

local AXIS_BITS <const> = 16

local AXIS_BITS_SIZE = 0
for i = 0, AXIS_BITS - 1 do
    AXIS_BITS_SIZE = AXIS_BITS_SIZE + (1 << i)
end

-- TODO: Create a SectorsContainer class so we can isolate sector sizes in an instance depending on usage.
local SECTOR_SIZE_X <const> = 128.0
local SECTOR_SIZE_Y <const> = 128.0
Sectorization.SECTOR_SIZE_X = SECTOR_SIZE_X
Sectorization.SECTOR_SIZE_Y = SECTOR_SIZE_Y

local function getSectorIdFromSector2d(x, y)
    return x | (y << AXIS_BITS)
end

local function getSector2dFromSectorId(sectorId)
    return sectorId & AXIS_BITS_SIZE, (sectorId >> AXIS_BITS) & AXIS_BITS_SIZE
end

---@return number
local function getSectorIdFromCoords(coords)
    -- 16384.0 is added to prevent negative numbers
    local sectorX = math_ceil((coords.x + 16384.0) / SECTOR_SIZE_X)
    local sectorY = math_ceil((coords.y + 16384.0) / SECTOR_SIZE_Y)

    -- This is getSectorIdFromSector2d content but we put it manually to remove the function call overhead, performance is critical in our case
    return sectorX | (sectorY << AXIS_BITS)
end

local function getNearbySectors(sectorId)
    local nearbySectors = {}
    local sector2dX, sector2dY = getSector2dFromSectorId(sectorId)

    for i = 1, SECTOR_DELTAS_LEN do
        local sectorDelta = SECTOR_DELTAS[i]
        -- This is getSectorIdFromSector2d content but we put it manually to remove the function call overhead, performance is critical in our case
        nearbySectors[i] = (sector2dX + sectorDelta.x) | ((sector2dY + sectorDelta.y) << AXIS_BITS)
    end

    return nearbySectors
end

Sectorization.GetSectorIdFromSector2d = getSectorIdFromSector2d
Sectorization.GetSector2dFromSectorId = getSector2dFromSectorId
Sectorization.GetSectorIdFromCoords = getSectorIdFromCoords
Sectorization.GetNearbySectors = getNearbySectors