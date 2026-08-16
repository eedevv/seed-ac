--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

URI = {}

-- Constants
local SURROGATE = {
    HIGH_START = 0xD800,
    HIGH_END = 0xDBFF,
    LOW_START = 0xDC00,
    LOW_END = 0xDFFF
}

local HEX = {[0]=48,49,50,51,52,53,54,55,56,57,65,66,67,68,69,70} -- 0-9A-F

local UNRESERVED = {
    [33]=true,  -- !
    [39]=true,  -- '
    [40]=true,  -- (
    [41]=true,  -- )
    [42]=true,  -- *
    [45]=true,  -- -
    [46]=true,  -- .
    [95]=true,  -- _
    [126]=true  -- ~
}

local URI_RESERVED = {
    [35]=true,  -- #
    [36]=true,  -- $
    [38]=true,  -- &
    [43]=true,  -- +
    [44]=true,  -- ,
    [47]=true,  -- /
    [58]=true,  -- :
    [59]=true,  -- ;
    [61]=true,  -- =
    [63]=true,  -- ?
    [64]=true   -- @
}

-- Helpers
local function toHex(byte)
    return string.char(HEX[byte >> 4], HEX[byte & 0xF])
end

local function isAlphaNumeric(byte)
    return (byte >= 48 and byte <= 57) or  -- 0-9
        (byte >= 65 and byte <= 90) or  -- A-Z
        (byte >= 97 and byte <= 122)    -- a-z
end

local function encodeChar(byte)
    return "%" .. toHex(byte)
end

local function encodeCodePoint(cp)
    if cp < 0x10000 then
        if cp >= SURROGATE.HIGH_START and cp <= SURROGATE.LOW_END then
            error("URI malformed: invalid UTF-16 surrogate")
        end
        return "%" .. toHex(cp >> 8) .. "%" .. toHex(cp & 0xFF)
    else
        cp = cp - 0x10000
        local high = SURROGATE.HIGH_START + (cp >> 10)
        local low = SURROGATE.LOW_START + (cp & 0x3FF)
        return "%" .. toHex(high >> 8) .. "%" .. toHex(high & 0xFF) ..
            "%" .. toHex(low >> 8) .. "%" .. toHex(low & 0xFF)
    end
end

local function getCodePoint(s, i)
    local high = (s:byte(i) << 8) + s:byte(i + 1)
    if high >= SURROGATE.HIGH_START and high <= SURROGATE.HIGH_END then
        if i + 3 > #s then
            error("URI malformed: incomplete surrogate pair")
        end
        local low = (s:byte(i + 2) << 8) + s:byte(i + 3)
        if low < SURROGATE.LOW_START or low > SURROGATE.LOW_END then
            error("URI malformed: invalid low surrogate")
        end
        return ((high - SURROGATE.HIGH_START) << 10) +
            (low - SURROGATE.LOW_START) + 0x10000, 4
    else
        if high >= SURROGATE.LOW_START and high <= SURROGATE.LOW_END then
            error("URI malformed: unpaired low surrogate")
        end
        return high, 2
    end
end

-- Core functions
local function encodeURI(uri)
    if type(uri) ~= "string" then uri = tostring(uri) end

    local result = {}
    local i = 1

    while i <= #uri do
        local byte = uri:byte(i)
        if byte >= 0x80 then
            -- UTF-16 encoding
            local cp, size = getCodePoint(uri, i)
            result[#result + 1] = encodeCodePoint(cp)
            i = i + size
        else
            -- ASCII encoding
            if isAlphaNumeric(byte) or UNRESERVED[byte] or URI_RESERVED[byte] then
                result[#result + 1] = string.char(byte)
            else
                result[#result + 1] = encodeChar(byte)
            end
            i = i + 1
        end
    end

    return table.concat(result)
end

local function encodeURIComponent(str)
    if type(str) ~= "string" then str = tostring(str) end

    local result = {}
    local i = 1

    while i <= #str do
        local byte = str:byte(i)
        if byte >= 0x80 then
            -- UTF-16 encoding
            local cp, size = getCodePoint(str, i)
            result[#result + 1] = encodeCodePoint(cp)
            i = i + size
        else
            -- ASCII encoding
            if isAlphaNumeric(byte) or UNRESERVED[byte] then
                result[#result + 1] = string.char(byte)
            else
                result[#result + 1] = encodeChar(byte)
            end
            i = i + 1
        end
    end

    return table.concat(result)
end

local function decodePercent(str, i)
    if i + 2 <= #str then
        local hex = str:sub(i + 1, i + 2)
        if hex:match("^%x%x$") then
            return string.char(tonumber(hex, 16)), i + 3
        end
    end
    error("URI malformed: invalid percent-encoding")
end

local function decodeURI(uri)
    if type(uri) ~= "string" then uri = tostring(uri) end

    local result = {}
    local i = 1

    while i <= #uri do
        local c = uri:sub(i, i)
        if c == "%" then
            local decoded, next_i = decodePercent(uri, i)
            local byte = decoded:byte()
            if URI_RESERVED[byte] then
                result[#result + 1] = "%" .. uri:sub(i + 1, i + 2)
            else
                result[#result + 1] = decoded
            end
            i = next_i
        else
            result[#result + 1] = c
            i = i + 1
        end
    end

    return table.concat(result)
end

local function decodeURIComponent(str)
    if type(str) ~= "string" then str = tostring(str) end

    local result = {}
    local i = 1

    while i <= #str do
        local c = str:sub(i, i)
        if c == "%" then
            local decoded, next_i = decodePercent(str, i)
            result[#result + 1] = decoded
            i = next_i
        else
            result[#result + 1] = c
            i = i + 1
        end
    end

    return table.concat(result)
end

if DEV then
    function TEST_URI()
        local tests = {
            {
                name = "Basic ASCII encoding",
                fn = function()
                    local encoded = encodeURI("Hello World")
                    assert(encoded == "Hello%20World",
                            string.format("Basic ASCII encoding failed. Got '%s', expected 'Hello%%20World'", encoded))
                end
            },
            {
                name = "UTF-16 surrogate pairs",
                fn = function()
                    local encoded = encodeURI("🌍")
                    assert(encoded == "%F0%9F%8C%8D",
                            string.format("UTF-16 surrogate pairs encoding failed. Got '%s', expected '%%F0%%9F%%8C%%8D'", encoded))
                end
            },
            {
                name = "Reserved characters",
                fn = function()
                    local encoded = encodeURI("https://example.com?q=test")
                    assert(encoded == "https://example.com?q=test",
                            string.format("Reserved chars encoding failed. Got '%s'", encoded))
                end
            },
            {
                name = "Component encoding",
                fn = function()
                    local encoded = encodeURIComponent("https://example.com")
                    assert(encoded == "https%3A%2F%2Fexample.com",
                            string.format("Component encoding failed. Got '%s', expected 'https%%3A%%2F%%2Fexample.com'", encoded))
                end
            },
            {
                name = "Decoding",
                fn = function()
                    local decoded = decodeURI("Hello%20World")
                    assert(decoded == "Hello World",
                            string.format("Basic decoding failed. Got '%s', expected 'Hello World'", decoded))
                end
            },
            {
                name = "Round trip",
                fn = function()
                    local original = "Hello 世界 🌍"
                    local roundTrip = decodeURI(encodeURI(original))
                    assert(roundTrip == original,
                            string.format("Round trip encoding/decoding failed. Got '%s', expected '%s'", roundTrip, original))
                end
            },
            {
                name = "Invalid UTF-16",
                fn = function()
                    local success = pcall(function() encodeURI(string.char(0xD8, 0x00)) end)
                    assert(not success, "Invalid UTF-16 validation failed")
                end
            }
        }

        print("\nRunning URI encoding/decoding tests:")
        print("=====================================")

        local passed = 0
        local failed = 0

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

URI.Encode = encodeURI
URI.EncodeComponent = encodeURIComponent
URI.Decode = decodeURI
URI.DecodeComponent = decodeURIComponent