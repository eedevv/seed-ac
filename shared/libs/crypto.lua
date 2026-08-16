--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Crypto = {}

local sbyte = string.byte
local schar = string.char
local sformat = string.format
local sgsub = string.gsub
local spack = string.pack
local srep = string.rep
local sunpack = string.unpack
local tconcat = table.concat
local tunpack = table.unpack

-- ============================================================================
-- SHA-1
-- ============================================================================

local function sha1(str)
    local len = #str
    local pad_zeros = (56 - len - 1) % 64
    str = str .. "\x80" .. srep("\0", pad_zeros) .. spack(">I8", len * 8)

    local h0 = 0x67452301
    local h1 = 0xEFCDAB89
    local h2 = 0x98BADCFE
    local h3 = 0x10325476
    local h4 = 0xC3D2E1F0

    local w = {}

    for chunk = 1, #str, 64 do
        local pos = chunk
        for i = 1, 16 do
            w[i], pos = sunpack(">I4", str, pos)
        end

        for i = 17, 80 do
            local x = w[i - 3] ~ w[i - 8] ~ w[i - 14] ~ w[i - 16]
            w[i] = ((x << 1) | (x >> 31)) & 0xFFFFFFFF
        end

        local a, b, c, d, e = h0, h1, h2, h3, h4

        -- Rounds 1-20: choice = (b & c) | (~b & d), via ternary trick
        for i = 1, 20 do
            local f = d ~ (b & (c ~ d))
            local temp = (((a << 5) | (a >> 27)) + f + e + 0x5A827999 + w[i]) & 0xFFFFFFFF
            e = d
            d = c
            c = ((b << 30) | (b >> 2)) & 0xFFFFFFFF
            b = a
            a = temp
        end

        -- Rounds 21-40: parity = b ~ c ~ d
        for i = 21, 40 do
            local f = b ~ c ~ d
            local temp = (((a << 5) | (a >> 27)) + f + e + 0x6ED9EBA1 + w[i]) & 0xFFFFFFFF
            e = d
            d = c
            c = ((b << 30) | (b >> 2)) & 0xFFFFFFFF
            b = a
            a = temp
        end

        -- Rounds 41-60: majority = (b & c) | (b & d) | (c & d), via majority trick
        for i = 41, 60 do
            local f = (b & (c | d)) | (c & d)
            local temp = (((a << 5) | (a >> 27)) + f + e + 0x8F1BBCDC + w[i]) & 0xFFFFFFFF
            e = d
            d = c
            c = ((b << 30) | (b >> 2)) & 0xFFFFFFFF
            b = a
            a = temp
        end

        -- Rounds 61-80: parity = b ~ c ~ d
        for i = 61, 80 do
            local f = b ~ c ~ d
            local temp = (((a << 5) | (a >> 27)) + f + e + 0xCA62C1D6 + w[i]) & 0xFFFFFFFF
            e = d
            d = c
            c = ((b << 30) | (b >> 2)) & 0xFFFFFFFF
            b = a
            a = temp
        end

        h0 = (h0 + a) & 0xFFFFFFFF
        h1 = (h1 + b) & 0xFFFFFFFF
        h2 = (h2 + c) & 0xFFFFFFFF
        h3 = (h3 + d) & 0xFFFFFFFF
        h4 = (h4 + e) & 0xFFFFFFFF
    end

    return sformat("%08x%08x%08x%08x%08x", h0, h1, h2, h3, h4)
end

-- ============================================================================
-- SHA-256
-- ============================================================================

local K256 <const> = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local function sha256(msg)
    local len = #msg
    local pad_zeros = (56 - len - 1) % 64
    msg = msg .. "\x80" .. srep("\0", pad_zeros) .. spack(">I8", len * 8)

    local h0 = 0x6a09e667
    local h1 = 0xbb67ae85
    local h2 = 0x3c6ef372
    local h3 = 0xa54ff53a
    local h4 = 0x510e527f
    local h5 = 0x9b05688c
    local h6 = 0x1f83d9ab
    local h7 = 0x5be0cd19

    local w = {}

    for chunk = 1, #msg, 64 do
        local pos = chunk
        for i = 1, 16 do
            w[i], pos = sunpack(">I4", msg, pos)
        end

        for t = 17, 64 do
            local x = w[t - 15]
            local y = w[t - 2]
            local s0 = (((x >> 7) | (x << 25)) ~ ((x >> 18) | (x << 14)) ~ (x >> 3)) & 0xFFFFFFFF
            local s1 = (((y >> 17) | (y << 15)) ~ ((y >> 19) | (y << 13)) ~ (y >> 10)) & 0xFFFFFFFF
            w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & 0xFFFFFFFF
        end

        local a, b, c, d, e, f, g, h = h0, h1, h2, h3, h4, h5, h6, h7

        for t = 1, 64 do
            local S1 = (((e >> 6) | (e << 26)) ~ ((e >> 11) | (e << 21)) ~ ((e >> 25) | (e << 7))) & 0xFFFFFFFF
            local ch = g ~ (e & (f ~ g))
            local temp1 = (h + S1 + ch + K256[t] + w[t]) & 0xFFFFFFFF
            local S0 = (((a >> 2) | (a << 30)) ~ ((a >> 13) | (a << 19)) ~ ((a >> 22) | (a << 10))) & 0xFFFFFFFF
            local maj = (a & (b | c)) | (b & c)
            local temp2 = (S0 + maj) & 0xFFFFFFFF

            h = g
            g = f
            f = e
            e = (d + temp1) & 0xFFFFFFFF
            d = c
            c = b
            b = a
            a = (temp1 + temp2) & 0xFFFFFFFF
        end

        h0 = (h0 + a) & 0xFFFFFFFF
        h1 = (h1 + b) & 0xFFFFFFFF
        h2 = (h2 + c) & 0xFFFFFFFF
        h3 = (h3 + d) & 0xFFFFFFFF
        h4 = (h4 + e) & 0xFFFFFFFF
        h5 = (h5 + f) & 0xFFFFFFFF
        h6 = (h6 + g) & 0xFFFFFFFF
        h7 = (h7 + h) & 0xFFFFFFFF
    end

    return sformat("%08x%08x%08x%08x%08x%08x%08x%08x", h0, h1, h2, h3, h4, h5, h6, h7)
end

-- ============================================================================
-- HMAC-SHA-256
-- ============================================================================

local function hex_to_bin(hex)
    return (sgsub(hex, "..", function(cc) return schar(tonumber(cc, 16)) end))
end

local function hashMacSha256(key, msg)
    if #key > 64 then
        key = hex_to_bin(sha256(key))
    end
    if #key < 64 then
        key = key .. srep("\0", 64 - #key)
    end

    local oKey = {}
    local iKey = {}
    for i = 1, 64 do
        local b = sbyte(key, i)
        oKey[i] = b ~ 0x5C
        iKey[i] = b ~ 0x36
    end

    local oKeyPad = schar(tunpack(oKey))
    local iKeyPad = schar(tunpack(iKey))

    return sha256(oKeyPad .. hex_to_bin(sha256(iKeyPad .. msg)))
end

-- ============================================================================
-- Base64
-- ============================================================================

local BASE64_CHARS <const> = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local BASE64_BYTES <const> = {}
for i = 1, 64 do
    BASE64_BYTES[i - 1] = sbyte(BASE64_CHARS, i)
end

local function base64Encode(data)
    local len = #data
    local out = {}
    local n = 0

    for i = 1, len - 2, 3 do
        local v = sunpack(">I3", data, i)
        n = n + 1
        out[n] = schar(
            BASE64_BYTES[(v >> 18) & 0x3F],
            BASE64_BYTES[(v >> 12) & 0x3F],
            BASE64_BYTES[(v >> 6) & 0x3F],
            BASE64_BYTES[v & 0x3F]
        )
    end

    local rem = len % 3
    if rem == 1 then
        local v = sbyte(data, len) << 16
        n = n + 1
        out[n] = schar(
            BASE64_BYTES[(v >> 18) & 0x3F],
            BASE64_BYTES[(v >> 12) & 0x3F]
        ) .. "=="
    elseif rem == 2 then
        local v = (sunpack(">I2", data, len - 1)) << 8
        n = n + 1
        out[n] = schar(
            BASE64_BYTES[(v >> 18) & 0x3F],
            BASE64_BYTES[(v >> 12) & 0x3F],
            BASE64_BYTES[(v >> 6) & 0x3F]
        ) .. "="
    end

    return tconcat(out)
end

Crypto.sha1 = sha1
Crypto.sha256 = sha256
Crypto.hashMacSha256 = hashMacSha256
Crypto.base64Encode = base64Encode

-- ============================================================================
-- Self-test: call TEST_CRYPTO() to verify correctness against known vectors
-- ============================================================================

function TEST_CRYPTO()
    local pass, fail = 0, 0
    local failures = {}

    local function check(label, got, expected)
        if got == expected then
            pass = pass + 1
        else
            fail = fail + 1
            failures[#failures + 1] = sformat("  [FAIL] %s\n    expected: %s\n    got:      %s", label, expected, got)
        end
    end

    -- SHA-1 (FIPS 180-4)
    check("sha1 ''",            sha1(""),                                                            "da39a3ee5e6b4b0d3255bfef95601890afd80709")
    check("sha1 'abc'",         sha1("abc"),                                                         "a9993e364706816aba3e25717850c26c9cd0d89d")
    check("sha1 fox dog",       sha1("The quick brown fox jumps over the lazy dog"),                 "2fd4e1c67a2d28fced849ee1bb76e7391b93eb12")
    check("sha1 fox cog",       sha1("The quick brown fox jumps over the lazy cog"),                 "de9f2c7fd25e1b3afad3e85a0bd17d9b100db4b3")
    check("sha1 56-byte vec",   sha1("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"),    "84983e441c3bd26ebaae4aa1f95129e5e54670f1")

    -- SHA-256 (FIPS 180-4)
    check("sha256 ''",          sha256(""),                                                          "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    check("sha256 'abc'",       sha256("abc"),                                                       "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    check("sha256 fox",         sha256("The quick brown fox jumps over the lazy dog"),               "d7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592")
    check("sha256 56-byte vec", sha256("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"),  "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1")

    -- HMAC-SHA-256 (RFC 4231)
    check("hmac-sha256 RFC4231-1", hashMacSha256(srep("\x0b", 20), "Hi There"),                                                                 "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7")
    check("hmac-sha256 RFC4231-2", hashMacSha256("Jefe", "what do ya want for nothing?"),                                                       "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
    check("hmac-sha256 RFC4231-6", hashMacSha256(srep("\xaa", 131), "Test Using Larger Than Block-Size Key - Hash Key First"),                  "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54")

    -- Base64 (RFC 4648)
    check("base64 ''",          base64Encode(""),                       "")
    check("base64 'f'",         base64Encode("f"),                      "Zg==")
    check("base64 'fo'",        base64Encode("fo"),                     "Zm8=")
    check("base64 'foo'",       base64Encode("foo"),                    "Zm9v")
    check("base64 'foob'",      base64Encode("foob"),                   "Zm9vYg==")
    check("base64 'fooba'",     base64Encode("fooba"),                  "Zm9vYmE=")
    check("base64 'foobar'",    base64Encode("foobar"),                 "Zm9vYmFy")
    check("base64 binary FF",   base64Encode("\xff\xff\xff"),                                                                                   "////")
    check("base64 alphabet",    base64Encode("\x00\x10\x83\x10\x51\x87\x20\x92\x8b\x30\xd3\x8f"),                                               "ABCDEFGHIJKLMNOP")

    -- Quick benchmark
    local payload = srep("Lorem ipsum dolor sit amet. ", 37) -- 1036 bytes (multi-chunk)
    local iters = 200

    local function bench(name, fn)
        local t0 = os.clock()
        for _ = 1, iters do fn() end
        local elapsed = os.clock() - t0
        local mb_per_s = (iters * #payload) / (1024 * 1024) / (elapsed > 0 and elapsed or 1e-9)
        return sformat("  %-8s %7.1f ms total (%6.3f ms/op, %7.2f MB/s)", name, elapsed * 1000, elapsed * 1000 / iters, mb_per_s)
    end

    local b_sha1 = bench("sha1",   function() sha1(payload) end)
    local b_sha256 = bench("sha256", function() sha256(payload) end)
    local b_hmac = bench("hmac",   function() hashMacSha256("supersecretkey", payload) end)
    local b_base64 = bench("base64", function() base64Encode(payload) end)

    print(sformat("[TEST_CRYPTO] %d passed, %d failed", pass, fail))
    for _, msg in ipairs(failures) do print(msg) end

    print(sformat("[TEST_CRYPTO] benchmark (%d iters @ %d-byte payload):", iters, #payload))
    print(b_sha1)
    print(b_sha256)
    print(b_hmac)
    print(b_base64)

    return fail == 0
end
