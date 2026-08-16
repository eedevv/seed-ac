--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

UUID = {}

local UUID_PATTERN <const> = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-[1-8]%x%x%x%-[89ab]%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
local EMPTY_UUID <const> = "00000000-0000-0000-0000-000000000000"
local FULL_UUID <const> = "ffffffff-ffff-ffff-ffff-ffffffffffff"

local function validate(uuid)
    return type(uuid) == "string" and (uuid:match(UUID_PATTERN) or uuid == EMPTY_UUID or uuid == FULL_UUID)
end

--[[
* Convert array of 16 byte values to UUID string format of the form:
* XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX
]]
--[==[
local byteToHex = {}

for i = 0, 255 do
    byteToHex[i] = string.format("%02x", i)
end
]==]

local function unsafeStringify(arr, offset)
    offset = offset or 1

    return ('%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x'):format(
        arr[offset + 0], arr[offset + 1], arr[offset + 2], arr[offset + 3],
        arr[offset + 4], arr[offset + 5],
        arr[offset + 6], arr[offset + 7],
        arr[offset + 8], arr[offset + 9],
        arr[offset + 10], arr[offset + 11], arr[offset + 12], arr[offset + 13], arr[offset + 14], arr[offset + 15]
    )

    --[==[ May be more efficient, needs testing
    return (
        byteToHex[arr[offset + 0]] ..
        byteToHex[arr[offset + 1]] ..
        byteToHex[arr[offset + 2]] ..
        byteToHex[arr[offset + 3]] ..
        '-' +
        byteToHex[arr[offset + 4]] ..
        byteToHex[arr[offset + 5]] ..
        '-' +
        byteToHex[arr[offset + 6]] ..
        byteToHex[arr[offset + 7]] ..
        '-' +
        byteToHex[arr[offset + 8]] ..
        byteToHex[arr[offset + 9]] ..
        '-' +
        byteToHex[arr[offset + 10]] ..
        byteToHex[arr[offset + 11]] ..
        byteToHex[arr[offset + 12]] ..
        byteToHex[arr[offset + 13]] ..
        byteToHex[arr[offset + 14]] ..
        byteToHex[arr[offset + 15]]
    )
    ]==]
end

local function stringify(arr, offset)
    local uuid <const> = unsafeStringify(arr, offset)

    if not validate(uuid) then
        error("Stringified UUID is invalid")
    end

    return uuid
end

local rnds8Pool <const> = table.create(256, 0) -- # of random values to pre-allocate
for i = 1, 256 do
    rnds8Pool[i] = 0
end

local poolPtr = #rnds8Pool

local function randomFillSync(buffer)
    for i = 1, #buffer do
        buffer[i] = math.random(0, 0xFF)
    end
end

local function rng(bytes)
    if poolPtr > #rnds8Pool - 16 then
        randomFillSync(rnds8Pool)
        poolPtr = 0
    end

    local rnds8 <const> = table.create(16, 0)

    for i = 1, 16 do
        rnds8[i] = rnds8Pool[poolPtr + i]
    end

    poolPtr = poolPtr + 16

    return rnds8
end

local function v4(buf, offset)
    local rnds <const> = rng()

    -- Per 4.4, set bits for version and `clock_seq_hi_and_reserved`
    rnds[7] = (rnds[7] & 0x0f) | 0x40
    rnds[9] = (rnds[9] & 0x3f) | 0x80

    -- Copy bytes to buffer, if provided
    if buf then
        offset = offset or 1

        for i = 1, 16 do
            buf[offset + i] = rnds[i]
        end

        return buf
    end

    return unsafeStringify(rnds)
end

if DEV then
    function UUID.TEST()
        local tests = {
            {
                name = "UUID v4 generation",
                fn = function()
                    local uuid = v4()
                    assert(validate(uuid), "Generated UUID is invalid: " .. uuid)
                end
            }
        }

        print("\nRunning UUID tests:")
        print("==============================")

        local passed, failed = 0, 0

        for i = 1, #tests do
            local test = tests[i]
            local success, error = pcall(test.fn)
            if success then
                print(string.format("✓ %s", test.name))
                passed = passed + 1
            else
                print(string.format("✗ %s:\n  %s", test.name, error))
                failed = failed + 1
            end
        end

        print(string.format("\nTests completed: %d passed, %d failed", passed, failed))
        return passed == #tests
    end
end

UUID.V4 = v4