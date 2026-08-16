--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ ULID Class ]]--
local strfind, strsub, strlen, mathfloor, error = string.find, string.sub, string.len, math.floor, error
ULID = {}

local ENCODING <const> = "0123456789ABCDEFGHJKMNPQRSTVWXYZ" -- Crockford's Base32
local ENCODING_LEN <const> = strlen(ENCODING)
local TIME_MAX <const> = mathfloor((2 ^ 48) - 1)
local TIME_LEN <const> = 10
local RANDOM_LEN <const> = 16

function ULID.decodeTime(id)
    if strlen(id) ~= TIME_LEN + RANDOM_LEN then
        error("ulid: malformed ulid")
    end

    local time = 0
    local timeStr = strsub(id, 0, TIME_LEN)

    for i = TIME_LEN, 1, -1 do
        local char = strsub(timeStr, i, i)
        local encodingIndex = strfind(ENCODING, char) - 1

        if encodingIndex == -1 then
            error("ulid: invalid character found: " .. char)
        end

        local powed = mathfloor(ENCODING_LEN ^ (TIME_LEN - i))
        time = time + (encodingIndex * powed)
    end

    if time > TIME_MAX then
        error("ulid: malformed ulid, timestamp too large")
    end

    return time
end