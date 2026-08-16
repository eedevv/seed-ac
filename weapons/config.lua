--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CFGWeapons
---@field Errors table
---@field AcidAttackRadius number
---@field AcidAttackDamage number
---@field AcidRagdollDuration number
---@field AllowDriveBy boolean
---@field WeaponInHandInVehicle boolean
---@field BrickZones { coords: vector4, model: string }[]

Errors = {
    [0x1] = i18nU('generic_error'),
    [0x2] = i18n('too_far'),
    [0x3] = i18nU('action_repeated_too_fast'),
    [0x4] = i18nU('already_have_brick'),
    [0x5] = i18nU('cant_do_action_now'),
    [0x6] = i18nU('not_enough_perms'),
}

AcidAttackRadius = 3.0
AcidAttackDamage = 20
AcidRagdollDuration = 15000

AllowDriveBy = not CHECK_SERVER_ID("hurricane")
WeaponInHandInVehicle = true
AcidAttackRadius = 3.0

if MAP == 'london' then
    BrickZones = {
        {
            coords =  vector4(-877.107, 1783.060, 6.055, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-842.941, 1811.698, 6.032, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-818.547, 1801.669, 5.970, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-801.926, 1783.617, 6.012, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-832.699, 1742.300, 6.025, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-1361.634, 1710.722, 10.102, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-1371.434, 1862.614, 7.837, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-1317.160, 1101.805, 6.616, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-1211.884, 2141.343, 6.784, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(746.499, 883.327, 4.167, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(1073.975, 1089.349, 4.293, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(1866.397, 621.323, 4.236, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(1362.097, 412.314, 4.272, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-540.573, 258.327, 6.454, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-947.546, -222.548, 5.689, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-577.880, -289.738, 5.141, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(-1599.138, 2317.269, 7.308, 287.492),
            model = 'prop_pile_dirt_02'
        },
        {
            coords =  vector4(1130.547, -232.689, 4.253, 287.492),
            model = 'prop_pile_dirt_02'
        },
    }
elseif CHECK_SERVER_ID("unity_legacy") or CHECK_SERVER_ID("unity") or DEV then
    BrickZones = {
        {
            coords = vec4(100.416, -1972.261, 19.879, 141.394),
            model = 'prop_pile_dirt_02'
        },
        {
            coords = vec4(367.504, -2045.783, 21.231, 33.263),
            model = 'prop_pile_dirt_02'
        },
        {
            coords = vec4(-1559.546, -434.992, 41.147, 166.366),
            model = 'prop_pile_dirt_02'
        },
        {
            coords = vec4(1572.460, 3595.036, 34.354, 293.706),
            model = 'prop_pile_dirt_02'
        }
    }
else
    BrickZones = {}
end
