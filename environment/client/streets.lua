--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CEnvironmentGTA5 : SHEnvironment
local m = iAm("environment")

if MAP == 'london' then
    GAME.RegisterStreet(`LONDON`, 'London', function(coords)
        return MAP == 'london' -- TODO: Better implementation
    end, -100)
elseif MAP == 'gta5' then
    GAME.RegisterStreet(`CAYO_PERICO`, 'Cayo Perico', function(coords)
        local cayoPerico = Modules.Get('cayo-perico')
        return cayoPerico and cayoPerico.IsCoordsInIsland(coords)
    end, -100)

    if HAS_ASSET('amb-roxwood-map') then
        local ROXWOOD_POLY = {
            vec2(-601.46343994141, 6486.9467773438),
            vec2(-429.30267333984, 6552.9780273438),
            vec2(-139.12440490723, 6806.7163085938),
            vec2(-23.132835388184, 7227.58984375),
            vec2(115.94255065918, 7657.556640625),
            vec2(-87.966720581055, 8392.9443359375),
            vec2(-1332.0024414062, 9502.1318359375),
            vec2(-4270.62109375, 9905.66796875),
            vec2(-5228.0849609375, 7019.9345703125),
            vec2(-3764.7297363281, 5480.2001953125)
        }

        GAME.RegisterStreet(`ROXWOOD`, 'Roxwood', function(coords)
            return Utils.Math.IsPointInPolygon(coords, ROXWOOD_POLY)
        end, -100)
    end
elseif MAP == 'ninja' then
    local KONOHA_POLY <const> = {
        vec2(2167.600, 583.989),
        vec2(2233.619, 930.502),
        vec2(2563.289, 1114.255),
        vec2(2589.137, 965.400),
        vec2(2754.897, 513.365),
        vec2(2577.248, 431.615),
        vec2(2373.494, 429.078)
    }

    GAME.RegisterStreet(`KONOHA`, 'Konoha', function(coords)
        return Utils.Math.IsPointInPolygon(coords, KONOHA_POLY)
    end, -100)

    local SUNA_POLY <const> = {
        vec2(-1077.576, 1907.790),
        vec2(-924.835, 1965.764),
        vec2(-647.895, 1613.659),
        vec2(-630.313, 1312.345),
        vec2(-792.952, 953.550),
        vec2(-1210.012, 1190.568),
        vec2(-1309.972, 1566.877),
        vec2(-1212.525, 1793.250)
    }

    GAME.RegisterStreet(`SUNA`, 'Suna', function(coords)
        return Utils.Math.IsPointInPolygon(coords, SUNA_POLY)
    end, -100)
end
