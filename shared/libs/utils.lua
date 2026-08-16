--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[
	Title : Utils Functions
	Description : Extends lua possibilites and allow dumb people to stop redundancy
	Author : Korioz & SmallDick N'gadi
]]

Utils = {}
Utils.String = {}
Utils.Math = {}
Utils.Table = {}

local baseSets = { "number", "upper", "lower" }

local charsets = {
    number = {},
    upper = {},
    lower = {},
    base58 = {},
    readableId = {}
}

for i = 48, 57 do charsets.number[#charsets.number + 1] = string.char(i) end
for i = 65, 90 do charsets.upper[#charsets.upper + 1] = string.char(i) end
for i = 97, 122 do charsets.lower[#charsets.lower + 1] = string.char(i) end

do
    local base58 <const> = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    for i = 1, #base58 do charsets.base58[i] = base58:sub(i, i) end
end

do
    local readableId <const> = "123456789ABCDEFGHJKLMNOPQRSTUVWXYZ"
    for i = 1, #readableId do charsets.readableId[i] = readableId:sub(i, i) end
end

function Utils.EvalFile(resource, file, env)
    env = env or {}
    env._G = env

    local code = LoadResourceFile(resource, file)
    load(code, code, "t", env)()

    return env
end

function Utils.LoadJsonFile(resource, file)
    local jsonData = LoadResourceFile(resource, file)
    return json.decode(jsonData)
end

--- Binary-safe version of LoadResourceFile.
--- With fxv2 OAL enabled, the LoadResourceFile wrapper returns the file
--- content through lua_pushstring (strlen-based), which truncates binary
--- data (e.g. msgpack) at the first NUL byte. Invoking the native directly
--- with ResultAsString goes through the scrString path and preserves the
--- full length.
---@param resource string
---@param file string
---@return string
function Utils.LoadBinaryFile(resource, file)
    return Citizen.InvokeNative(`LOAD_RESOURCE_FILE`, resource, file, Citizen.ResultAsString())
end

function Utils.FlagNextFrame(curValue, value)
    if type(curValue) == "boolean" then
        curValue = curValue and 1 or 0
    end

    if curValue == nil or curValue == 1 then
        if not value then
            return nil
        end

        return 1
    end

    return value and curValue | 1 or curValue & 2
end

function Utils.FlagThisFrame(curValue)
    if curValue == nil or curValue == 2 then
        return nil
    end

    return 2
end

function Utils.IsFlagThisFrame(curValue)
    return curValue ~= nil and curValue & 2 == 2
end

function Utils.RGB(value)
    return value.r, value.g, value.b
end

function Utils.RGBA(value)
    return value.r, value.g, value.b, value.a
end

function Utils.HexToRGB(hex)
    hex = hex:gsub('#', '')

    if hex:len() == 3 then
        return tonumber(hex:sub(1, 1), 16) * 17, tonumber(hex:sub(2, 2), 16) * 17, tonumber(hex:sub(3, 3), 16) * 17
    elseif hex:len() == 6 then
        return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
    end

    return 0, 0, 0
end

function Utils.RGBToHex(r, g, b)
    return ('#%02x%02x%02x'):format(r, g, b)
end

function Utils.IsValidRGB(color)
    if not color or not color.r or not color.g or not color.b then
        return false
    end

    if color.r > 255 or color.g > 255 or color.b > 255 then
        return false
    end

    if color.r < 0 or color.g < 0 or color.b < 0 then
        return false
    end

    return true
end

---@param timestamp number
function Utils.IsValidTimestamp(timestamp)
    if type(timestamp) ~= 'number' then
        return false
    end

    return timestamp >= 0 and timestamp <= 2147483647
end

-- Accepted ASCII characters: alphanumerics plus space, hyphen, slash and apostrophe.
local ASCII_INPUT_PATTERN <const> = "^[%w/'%- ]+$"
local NON_ASCII_BYTE <const> = "[\128-\255]"

-- Accented letters have to be matched by codepoint rather than by byte. A Lua character
-- class holds bytes, so spelling them out as "[éèà]" really means "any of the bytes
-- \195\169\168\160", which both accepts sequences nobody wrote and rejects the accents
-- that happen to share no byte with the list. These ranges cover Latin-1 Supplement and
-- Latin Extended-A, which is every accent used in French plus the other european
-- alphabets players type. The two maths operators sitting inside Latin-1 are excluded.
local ALLOWED_LETTER_RANGES <const> = {
    { 0x00C0, 0x00D6 }, -- À..Ö
    { 0x00D8, 0x00F6 }, -- Ø..ö, skipping × U+00D7
    { 0x00F8, 0x00FF }, -- ø..ÿ, skipping ÷ U+00F7
    { 0x0100, 0x017F }, -- Latin Extended-A: œ, š, ž, ł, ć and friends
}

-- Blank codepoints that Lua's ASCII-only `%s` does not match, as raw UTF-8 byte
-- patterns so a string never has to be decoded to be normalised. Without these an
-- "empty" message can be smuggled past minLength using no-break or zero-width spaces.
local UNICODE_BLANK_PATTERNS <const> = {
    "\194\160",            -- U+00A0 no-break space
    "\226\128[\128-\139]", -- U+2000..U+200B en/em/thin/hair/zero-width spaces
    "\226\128\175",        -- U+202F narrow no-break space
    "\226\129\159",        -- U+205F medium mathematical space
    "\227\128\128",        -- U+3000 ideographic space
    "\239\187\191",        -- U+FEFF zero-width no-break space
}

-- Lead bytes of every sequence above, used to skip the rewrite entirely for the
-- common case of plain ASCII or accented latin text.
local UNICODE_BLANK_LEAD_BYTES <const> = "[\194\226\227\239]"

---@param s string
---@return string
local function replaceUnicodeBlanks(s)
    if not s:find(UNICODE_BLANK_LEAD_BYTES) then
        return s
    end

    for i = 1, #UNICODE_BLANK_PATTERNS do
        s = s:gsub(UNICODE_BLANK_PATTERNS[i], " ")
    end

    return s
end

---@param code number
---@return boolean
local function isAllowedLetter(code)
    for i = 1, #ALLOWED_LETTER_RANGES do
        local range = ALLOWED_LETTER_RANGES[i]

        if code >= range[1] and code <= range[2] then
            return true
        end
    end

    return false
end

--- Whitelist check for `ValidateInputString`. The caller must have already confirmed the
--- string is well formed UTF-8, because `utf8.codes` raises on malformed input.
---@param s string
---@return boolean
local function hasOnlyAllowedCharacters(s)
    if s == "" then
        return false
    end

    if not s:find(NON_ASCII_BYTE) then
        return s:find(ASCII_INPUT_PATTERN) ~= nil
    end

    for _, code in utf8.codes(s) do
        local isAscii = (code >= 48 and code <= 57)   -- 0-9
            or (code >= 65 and code <= 90)            -- A-Z
            or (code >= 97 and code <= 122)           -- a-z
            or code == 32                             -- space
            or code == 39                             -- '
            or code == 45                             -- -
            or code == 47                             -- /

        if not isAscii and not isAllowedLetter(code) then
            return false
        end
    end

    return true
end

---@class InputStringOptions
---@field minLength? number Minimum length in codepoints, measured after normalisation. Defaults to 1.
---@field maxLength? number Maximum length in codepoints, measured after normalisation. Defaults to 32.
---@field allowAllCharacters? boolean Skip the character whitelist. Defaults to false.
---@field trim? boolean Strip surrounding whitespace before validating. Defaults to true.
---@field collapseWhitespace? boolean Squash interior whitespace runs into a single space. Defaults to false.

--- Validates a user supplied string and returns the normalised value that should be stored.
--- An empty string is a legitimate result when minLength is 0.
---
--- Length is always measured *after* normalisation, so a whitespace only string fails any
--- minLength of 1 or more, and padding cannot be used to inflate a string past maxLength.
---@param str any Anything may be passed; a non-string is simply invalid.
---@param options? InputStringOptions
---@return string? normalized The value to persist, or nil when the input is rejected.
function Utils.ValidateInputString(str, options)
    if type(str) ~= 'string' then
        return nil
    end

    local minLength = options?.minLength or 1
    local maxLength = options?.maxLength or 32
    local allowAllCharacters = options?.allowAllCharacters or false
    local collapseWhitespace = options?.collapseWhitespace or false
    local trim = options?.trim

    if trim == nil then
        trim = true
    end

    if trim or collapseWhitespace then
        str = replaceUnicodeBlanks(str)

        if collapseWhitespace then
            str = (str:gsub("%s+", " "))
        end

        if trim then
            str = (str:gsub("^%s+", ""))
            str = (str:gsub("%s+$", ""))
        end
    end

    -- nil means malformed UTF-8, which is a rejection reason of its own and also has to
    -- happen before the whitelist, whose `utf8.codes` walk raises on a bad sequence
    local strLen = utf8.len(str)
    if not strLen or strLen < minLength or strLen > maxLength then
        return nil
    end

    if not allowAllCharacters and not hasOnlyAllowedCharacters(str) then
        return nil
    end

    return str
end

---@param value any Anything may be passed; a non-number is simply invalid.
---@param min? number Inclusive lower bound.
---@param max? number Inclusive upper bound.
---@return integer? The validated integer, or nil when the value is rejected.
function Utils.ValidateInteger(value, min, max)
    if type(value) ~= 'number' then
        return nil
    end

    local integer = math.tointeger(value)
    if not integer then
        return nil
    end

    if (min and integer < min) or (max and integer > max) then
        return nil
    end

    return integer
end

function Utils.IsValidMail(mail)
    return type(mail) == 'string' and mail:len() <= 120 and mail:match('^[%w-%.]+@.+$')
end

function Utils.IsValidInputPhoneNumber(num)
    if type(num) ~= 'number' then
        return false
    end

    local numStr = tostring(num)
    if numStr:len() ~= 7 then
        return false
    end

    return true
end

---@deprecated Use IsValidMediaUrl for image URLs instead
function Utils.IsValidImgBbURL(url)
    local urlLen = url:len()
    if urlLen < 30 or urlLen > 100 then
        return false
    end

    local pattern = "^https://i.ibb.co/([%w-]+)/([%w-]+).([pj][np][ge]?[gif])$"
    if string.match(url, pattern) then
        return true
    end

    return false
end

function Utils.IsValidMediaUrl(url)
    local allowedDomains = {
        "^https://i.ibb.co/([%w-]+)/([%w-]+).([pj][np][ge]?[gif])$",
        "^https://i.goopics.net/([%w-]+).([pj][np][ge]?[gif])$"
    }

    if CHECK_SERVER(eServerType.PNP) then
        allowedDomains[#allowedDomains + 1] = "^https://public%-cdn%-images%.s3%.sbg%.io%.cloud%.ovh%.net/[%w%-%._/]+.([pj][np][ge]?[gif])$"
    end

    local urlLen = url:len()
    if urlLen < 30 or urlLen > 100 then
        return false
    end

    for i = 1, #allowedDomains do
        local pattern = allowedDomains[i]
        if string.match(url, pattern) then
            return true
        end
    end

    return false
end

-- no subdomain will default to true
-- true allow any subdomain or none, false disallow any subdomain
-- a string subdomain will force the url to contain it
---@param url string
---@param protocol string
---@param domain string
---@param subdomain? string | boolean
function Utils.IsValidUrl(url, protocol, domain, subdomain)
    protocol = ('%s://'):format(protocol)
    local protocolLen = protocol:len()
    if not url or url:sub(1, protocolLen) ~= protocol then
        return false
    end

    local nextPos = protocolLen + 1

    if type(subdomain) == 'string' then
        subdomain = ('%s.'):format(subdomain)
        local subdomainLen = subdomain:len()
        if url:sub(nextPos, (nextPos - 1) + subdomainLen) ~= subdomain then
            return false
        end

        nextPos = nextPos + subdomainLen

        local domainStartPos = url:find(('%s/'):format(domain), nextPos)
        if not domainStartPos or domainStartPos - nextPos ~= 0 then
            return false
        end
    else
        if subdomain == nil then
            subdomain = true
        end

        local domainStartPos = url:find(('%s/'):format(domain), nextPos)
        if not domainStartPos then
            return false
        end

        if domainStartPos > nextPos then
            if not subdomain then
                return false
            end

            local possibleSubdomain = url:sub(nextPos, domainStartPos - 1)
            if not possibleSubdomain then
                return false
            end

            nextPos = nextPos + possibleSubdomain:len()
        end

        if domainStartPos - nextPos ~= 0 then
            return false
        end
    end

    return true
end

function Utils.IsValidYoutubeUrl(url)
    return Utils.IsValidUrl(url, 'https', 'youtube.com') or
        Utils.IsValidUrl(url, 'https', 'youtu.be')
end

local IpTypes = {
    Invalid = -1,
    IPv4 = 0,
    IPv6 = 1
}

Utils.IpTypes = IpTypes

function Utils.GetIpType(ip)
    if type(ip) ~= 'string' then
        return IpTypes.Invalid
    end

    -- check for format 1.11.111.111 for ipv4
    local v4Chunks = { ip:match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$') }

    if #v4Chunks == 4 then
        for i = 1, #v4Chunks do
            if tonumber(v4Chunks[i]) > 255 then
                return IpTypes.Invalid
            end
        end

        return IpTypes.IPv4
    end

    -- check for ipv6 format, should be 8 'chunks' of numbers/letters
    -- without leading/trailing chars
    -- or fewer than 8 chunks, but with only one `::` group
    local pattern = ('^%s'):format(('([a-fA-F0-9]*):'):rep(8):gsub(':$', '$'))
    local v6Chunks = { ip:match(pattern) }

    if #v6Chunks == 8 or #v6Chunks < 8 and ip:match('::') and not ip:gsub('::', '', 1):match('::') then
        for i = 1, #v6Chunks do
            if v6Chunks[i]:len() > 0 and tonumber(v6Chunks[i], 16) > 0xFFFF then
                return IpTypes.Invalid
            end
        end

        return IpTypes.IPv6
    end

    return IpTypes.Invalid
end

--- True when the value is not a string, or holds nothing but whitespace. Zero-width and
--- no-break characters count as whitespace so they cannot be used to fake a filled field.
function Utils.String.IsEmpty(s)
    if type(s) ~= "string" then
        return true
    end

    return replaceUnicodeBlanks(s):find("%S") == nil
end

--@table customSets = { "number" | "upper" | "lower" }
function Utils.String.GetRandom(length, customSets)
    if length > 0 then
        local setsSelected = customSets or baseSets
        local setSelected = charsets[setsSelected[#setsSelected == 1 and 1 or math.random(1, #setsSelected)]]
        return Utils.String.GetRandom(length - 1, customSets) .. setSelected[math.random(1, #setSelected)]
    end

    return ""
end

--- Strips leading and trailing whitespace.
---@param s string
---@return string
function Utils.String.Trim(s)
    local res = s:gsub("^%s+", "")
    res = res:gsub("%s+$", "")

    return res
end

--- Strips every whitespace character, interior ones included.
---@param s string
---@return string
function Utils.String.FullTrim(s)
    local res = s:gsub("%s+", "")

    return res
end

--- Drops everything outside printable ASCII, returning "" when nothing meaningful is left.
---@param s string
---@return string
function Utils.String.Sanitize(s)
    local res = s:gsub("[^\32-\126]", "")

    if res:find("%S") == nil then
        return ""
    end

    return res
end

function Utils.String.Split(s, sep)
    local t = {}

    for str in s:gmatch(('([^%s]+)'):format(sep or '%s')) do
        t[#t + 1] = str
    end

    return t
end

function Utils.String.UpperFirst(s)
    return s:gsub("^%l", string.upper)
end

function Utils.String.LowerFirst(s)
    return s:gsub("^%u", string.lower)
end

function Utils.String.RFind(s, pattern, pos)
    pos = pos or #s
    s = s:sub(1, pos):reverse()
    local idx = s:find(pattern)

    if not idx then
        return nil
    end

    return #s - idx + 1
end

function Utils.String.StartsWith(s, prefix)
    return s:sub(1, #prefix) == prefix
end

function Utils.String.EndsWith(s, suffix)
    return s:sub(-#suffix) == suffix
end

-- Escape PCRE/MongoDB regex special characters so the string can be safely
-- embedded in a $regex query (or any PCRE pattern) as a literal value.
function Utils.String.EscapeRegex(s)
    return (s:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%|\\{}]", "\\%0"))
end

--[[ STRING LIBRARY EXTENSION ]]--
for funcName, func in pairs(Utils.String) do
    string[Utils.String.LowerFirst(funcName)] = func
end

---@param value number | vector2 | vector3 | vector4 | quat
---@param numDecimal? number
---@return number | vector2 | vector3 | vector4 | quat
function Utils.Math.Round(value, numDecimal)
    if math.type(value) ~= "float" then
        value = value + 0.0
    end

    if type(value) == "vector2" then
        return vector2(Utils.Math.Round(value.x, numDecimal), Utils.Math.Round(value.y, numDecimal))
    end

    if type(value) == "vector3" then
        return vector3(Utils.Math.Round(value.x, numDecimal), Utils.Math.Round(value.y, numDecimal), Utils.Math.Round(value.z, numDecimal))
    end

    if type(value) == "vector4" then
        return vector4(Utils.Math.Round(value.x, numDecimal), Utils.Math.Round(value.y, numDecimal), Utils.Math.Round(value.z, numDecimal), Utils.Math.Round(value.w, numDecimal))
    end

    if type(value) == "quat" then
        return quat(Utils.Math.Round(value.w, numDecimal), Utils.Math.Round(value.x, numDecimal), Utils.Math.Round(value.y, numDecimal), Utils.Math.Round(value.z, numDecimal))
    end

    if numDecimal then
        local power = 10 ^ numDecimal
        return math.floor((value * power) + 0.5) / power
    end

    return math.floor(value + 0.5)
end

function Utils.Math.RoundVector(value, decimal)
    decimal = decimal or 1
    return vector3(Utils.Math.Round(value.x, decimal), Utils.Math.Round(value.y, decimal), Utils.Math.Round(value.z, decimal))
end

function Utils.Math.Lerp(a, b, t)
    if t > 1 then
        t = 1
    end

    return a + (b - a) * t
end

function Utils.Math.LerpAngle(a, b, t)
    local delta = (b - a) % 360
    if delta > 180 then
        delta -= 360
    end
    return (a + delta * t) % 360
end

function Utils.Math.CenterOfVectors(vectors)
    local sum = vec3(0)

    if not vectors or #vectors == 0 then
        return sum
    end

    for i = 1, #vectors do
        sum += vectors[i]
    end

    return sum / #vectors
end

function Utils.Math.GroupDigits(value)
    local left, num, right = string.match(value, "^([^%d]*%d)(%d*)(.-)$")
    return left .. (num:reverse():gsub("(%d%d%d)", "%1" .. i18n('locale_digit_grouping_symbol')):reverse()) .. right
end

function Utils.Math.LimitWithinRange(num, min, max)
    return math.min(math.max(num, min or -0x7FFFFFFF), max or 0x7FFFFFFF)
end

-- Convert radians to degrees
function Utils.Math.Rad2deg(rad)
    return rad * (180.0 / math.pi)
end

-- Convert degrees to radians
function Utils.Math.Deg2rad(deg)
    return deg * (math.pi / 180.0)
end

-- Normalize a vector to have a magnitude of 1
function Utils.Math.NormalizeVector(vector)
    local magnitude = #vector -- GLM provides magnitude via the # operator
    if magnitude == 0 then
        return vector3(0, 0, 0)
    end
    return vector / magnitude
end

local normalizeVector = Utils.Math.NormalizeVector

function Utils.Math.CrossProduct(a, b)
    return vector3(
            a.y * b.z - a.z * b.y,
            a.z * b.x - a.x * b.z,
            a.x * b.y - a.y * b.x
    )
end

function Utils.Math.GetDirectionVector(sourceCoords, destCoords)
    -- Create direction vector by subtracting source from destination
    local direction = sourceCoords - destCoords
    -- Normalize the direction vector
    return normalizeVector(direction)
end

function Utils.Math.GetDirectionVector2D(sourceCoords, destCoords)
    local direction = sourceCoords - destCoords
    -- Zero out the Y component to make it horizontal only
    direction = vector3(direction.x, 0.0, direction.z)
    return normalizeVector(direction)
end

function Utils.Math.RotationToDirection(rotation)
    local adjustedRotation = vec3((math.pi / 180) * rotation.x, (math.pi / 180) * rotation.y, (math.pi / 180) * rotation.z)
    return vec3(-math.sin(adjustedRotation.z) * math.abs(math.cos(adjustedRotation.x)), math.cos(adjustedRotation.z) * math.abs(math.cos(adjustedRotation.x)), math.sin(adjustedRotation.x))
end

-- Calculate the rotation angles (yaw and pitch) from the direction vector
function Utils.Math.DirectionToRotation(direction, offset)
    offset = offset or vec3(0)

    local dx, dy, dz = direction.x, direction.y, direction.z

    -- Calculate yaw (horizontal angle in XY plane)
    local yaw = (math.atan(dy, dx) * 180 / math.pi) + offset.z

    -- Calculate pitch (vertical angle)
    local pitch = -(math.atan(dz, math.sqrt(dx * dx + dy * dy)) * 180 / math.pi) + offset.x

    -- Return pitch and yaw in degrees (roll is assumed 0)
    return vec3(pitch, 0.0, yaw)
end

function Utils.Math.RotAnglesToVec(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local num = math.abs(math.cos(x))
    return vector3(-math.sin(z) * num, math.cos(z) * num, math.sin(x))
end

function Utils.Math.ScaleMatrix(matrix, scale)
    if not matrix then
        return nil
    end

    if not scale or scale == 1 then
        return matrix[1], matrix[2], matrix[3], matrix[4]
    end

    local forward, right, up, position = matrix[1], matrix[2], matrix[3], matrix[4]

    return forward * scale, right * scale, up * scale, position
end

---@param startPos vector3
---@param endPos vector3
---@param thickness vector3
---@return vector3[] corners
function Utils.Math.BuildSegmentOBB(startPos, endPos, thickness)
    local segment = endPos - startPos
    local length = #segment

    if length <= 0.001 then
        return nil
    end

    local forward = Utils.Math.NormalizeVector(segment)

    local worldUp = vec3(0.0, 0.0, 1.0)
    local right = Utils.Math.CrossProduct(forward, worldUp)

    if #right <= 0.001 then
        worldUp = vec3(1.0, 0.0, 0.0)
        right = Utils.Math.CrossProduct(forward, worldUp)
    end

    right = Utils.Math.NormalizeVector(right)
    local up = Utils.Math.CrossProduct(right, forward)

    local halfForward = forward * (length * 0.5)
    local halfRight = right * thickness.x
    local halfUp = up * thickness.y

    local center = (startPos + endPos) * 0.5

    local f = halfForward
    local r = halfRight
    local u = halfUp

    return {
        center - r - u - f,
        center + r - u - f,
        center + r + u - f,
        center - r + u - f,

        center - r - u + f,
        center + r - u + f,
        center + r + u + f,
        center - r + u + f,
    }
end

---@param point vector3
---@param startPos vector3
---@param endPos vector3
---@param thickness vector3
---@return boolean
function Utils.Math.IsPointInOBB(point, startPos, endPos, thickness)
    local segment = endPos - startPos
    local length = #segment

    if length <= 0.001 then
        return false
    end

    local forward = Utils.Math.NormalizeVector(segment)

    local worldUp = vec3(0,0,1)
    local right = Utils.Math.CrossProduct(forward, worldUp)

    if #right <= 0.001 then
        worldUp = vec3(1,0,0)
        right = Utils.Math.CrossProduct(forward, worldUp)
    end

    right = Utils.Math.NormalizeVector(right)
    local up = Utils.Math.CrossProduct(right, forward)

    local center = (startPos + endPos) * 0.5

    local localPoint = point - center

    local pr = glm.dot(localPoint, right)
    local pu = glm.dot(localPoint, up)
    local pf = glm.dot(localPoint, forward)

    local halfRight = thickness.x
    local halfUp = thickness.y
    local halfForward = length * 0.5

    if math.abs(pr) > halfRight then return false end
    if math.abs(pu) > halfUp then return false end
    if math.abs(pf) > halfForward then return false end

    return true
end

---@param point vector3
---@param corners vector3[]
function Utils.Math.IsPointInOBBFromCorners(point, corners)
    local center = (corners[1] + corners[7]) * 0.5

    local right = Utils.Math.NormalizeVector(corners[2] - corners[1])
    local up = Utils.Math.NormalizeVector(corners[4] - corners[1])
    local forward = Utils.Math.NormalizeVector(corners[5] - corners[1])

    local halfRight = #(corners[2] - corners[1]) * 0.5
    local halfUp = #(corners[4] - corners[1]) * 0.5
    local halfForward = #(corners[5] - corners[1]) * 0.5

    local localPoint = point - center

    local pr = glm.dot(localPoint, right)
    local pu = glm.dot(localPoint, up)
    local pf = glm.dot(localPoint, forward)

    if math.abs(pr) > halfRight then return false end
    if math.abs(pu) > halfUp then return false end
    if math.abs(pf) > halfForward then return false end

    return true
end

local function isPointInTriangle(point, triangle)
    local p0, p1, p2 = triangle[1], triangle[2], triangle[3]
    local p0X, p0Y, p1X, p1Y, p2X, p2Y = p0.x, p0.y, p1.x, p1.y, p2.x, p2.y
    local pointX, pointY = point.x, point.y

    local area = 0.5 * (-p1Y * p2X + p0Y * (-p1X + p2X) + p0X * (p1Y - p2Y) + p1X * p2Y)

    local s = 1 / (2 * area) * (p0Y * p2X - p0X * p2Y + (p2Y - p0Y) * pointX + (p0X - p2X) * pointY)
    local t = 1 / (2 * area) * (p0X * p1Y - p0Y * p1X + (p0Y - p1Y) * pointX + (p1X - p0X) * pointY)

    local orientation = (p1X - p0X) * (p2Y - p0Y) - (p2X - p0X) * (p1Y - p0Y)
    if orientation < 0 then p1, p2 = p2, p1 end

    return s >= 0 and t >= 0 and s + t <= 1
end

local function isVertexEar(prevVertex, currentVertex, nextVertex, vertices)
    local triangle = { prevVertex, currentVertex, nextVertex }

    for i = 1, #vertices do
        local vertex = vertices[i]

        if vertex ~= prevVertex and vertex ~= currentVertex and vertex ~= nextVertex then
            if isPointInTriangle(vertex, triangle) then
                return false
            end
        end
    end

    return true
end

function Utils.Math.EarClipping(polygon, inverted)
    local triangles = {}
    local vertices = {}
    local numVertices = #polygon

    for i = 1, numVertices do vertices[i] = polygon[i] end

    while numVertices >= 3 do
        for i = 1, numVertices do
            local prevIndex = (i - 2) % numVertices + 1
            local currentIndex = (i - 1) % numVertices + 1
            local nextIndex = i % numVertices + 1
            local prevVertex = vertices[prevIndex]
            local currentVertex = vertices[currentIndex]
            local nextVertex = vertices[nextIndex]
            local isEar = isVertexEar(prevVertex, currentVertex, nextVertex, vertices)

            if isEar then
                local triangle = { prevVertex, inverted and nextVertex or currentVertex, inverted and currentVertex or nextVertex } -- Inversion de l'ordre des sommets
                triangles[#triangles + 1] = triangle
                table.remove(vertices, currentIndex)
                numVertices = numVertices - 1
                break
            end
        end
    end

    return triangles
end

function Utils.Math.IsPointInPolygon(p, points)
    local pointsLen = #points
    local wn = 0
    local pX, pY = p.x, p.y

    for i = 1, pointsLen do
        local a = points[i]
        local bIdx = (i + 1) % (pointsLen + 1)
        bIdx = bIdx == 0 and 1 or bIdx
        local b = points[bIdx]

        if a.y <= pY then
            if b.y > pY and ((b.x - a.x) * (pY - a.y) - (pX - a.x) * (b.y - a.y)) > 0 then
                wn = wn + 1
            end
        elseif b.y <= pY and ((b.x - a.x) * (pY - a.y) - (pX - a.x) * (b.y - a.y)) < 0 then
            wn = wn - 1
        end
    end

    return wn ~= 0
end

function Utils.Math.CoordsToReadableString(coords, noAxis)
    local coordsType = type(coords)

    if coordsType == "vector2" then
        if noAxis then
            return ('%.2f, %.2f'):format(coords.x, coords.y)
        end

        return ('X: %.2f, Y: %.2f'):format(coords.x, coords.y)
    end

    if coordsType == "vector3" then
        if noAxis then
            return ('%.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z)
        end

        return ('X: %.2f, Y: %.2f, Z: %.2f'):format(coords.x, coords.y, coords.z)
    end

    if coordsType == "vector4" then
        if noAxis then
            return ('%.2f, %.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z, coords.w)
        end

        return ('X: %.2f, Y: %.2f, Z: %.2f, W: %.2f'):format(coords.x, coords.y, coords.z, coords.w)
    end

    return ("Unsupported coordinate type: %s"):format(coordsType)
end

--[[Purpose: Give the heading to apply to first param to look
    to second param--]]
---@param fromCoords vector3
---@param toCoords vector3
function Utils.Math.GetHeadingForCoords(fromCoords, toCoords)
    local direction = toCoords - fromCoords

    local angle = math.atan(direction.y, direction.x)
    local heading = (angle * 180.0 / math.pi) - 90.0
    if heading < 0 then
        heading += 360.0
    end

    return heading
end

function Utils.Math.RotateVector(vec, heading)
    local rad = math.rad(heading)
    local cos = math.cos(rad)
    local sin = math.sin(rad)

    return vector3(
        vec.x * cos - vec.y * sin,
        vec.x * sin + vec.y * cos,
        vec.z
    )
end

---@param heading number
---@return number
function Utils.Math.GetOppositeHeading(heading)
    return heading + 180.0 % 360.0
end

function Utils.Math.FromMinMax(min, max)
    if not min then
        return
    end

    if not max then
        max = min
        min = 1
    end

    local t = { }

    for i = min, max do
        t[#t + 1] = tostring(i)
    end

    return t
end

function Utils.Table.Has(t, value, key)
    if key then
        for i = 1, #t do
            if t[i][key] == value then
                return true
            end
        end
    else
        for i = 1, #t do
            if t[i] == value then
                return true
            end
        end
    end

    return false
end

function Utils.Table.Length(t)
    local count = 0

    for _ in pairs(t) do
        count += 1
    end

    return count
end

function Utils.Table.MakeSet(t)
    local set = {}

    for i = 1, #t do
        set[t[i]] = true
    end

    return set
end

function Utils.Table.ToSet(t, dest)
    for i = 1, #t do
        dest[t[i]] = true
    end
end

function Utils.Table.IndexOf(t, value, key)
    if key then
        for i = 1, #t do
            if t[i][key] == value then
                return i
            end
        end
    else
        for i = 1, #t do
            if t[i] == value then
                return i
            end
        end
    end

    return -1
end

function Utils.Table.LastIndexOf(t, value, key)
    if key then
        for i = #t, 1, -1 do
            if t[i][key] == value then
                return i
            end
        end
    else
        for i = #t, 1, -1 do
            if t[i] == value then
                return i
            end
        end
    end

    return -1
end

function Utils.Table.Find(t, cb)
    for i = 1, #t do
        if cb(t[i]) then
            return t[i]
        end
    end

    return nil
end

function Utils.Table.FindIndex(t, cb)
    for i = 1, #t do
        if cb(t[i]) then
            return i
        end
    end

    return -1
end

function Utils.Table.Filter(t, cb)
    local newT = {}

    for i = 1, #t do
        if cb(t[i]) then
            newT[#newT + 1] = t[i]
        end
    end

    return newT
end

function Utils.Table.Map(t, cb)
    local newT = {}

    for i = 1, #t do
        newT[i] = cb(t[i], i)
    end

    return newT
end

function Utils.Table.Reverse(t)
    local newT = {}

    if #t > 0 then
        for i = #t, 1, -1 do
            newT[#newT + 1] = t[i]
        end
    end

    return newT
end

function Utils.Table.Invert(t)
    local newT = {}

    for k, v in pairs(t) do
        newT[v] = k
    end

    return newT
end

function Utils.Table.IClone(t, withoutMeta)
    if type(t) ~= 'table' then
        return t
    end

    local newT = {}

    for i = 1, #t do
        if type(t[i]) == 'table' then
            newT[i] = Utils.Table.Clone(t[i])
        else
            newT[i] = t[i]
        end
    end

    if not withoutMeta then
        setmetatable(newT, getmetatable(t))
    end

    return newT
end

function Utils.Table.Clone(t, withoutMeta)
    if type(t) ~= "table" then
        return t
    end

    local newT = table.clone(t)

    if not withoutMeta then
        setmetatable(newT, getmetatable(t))
    end

    return newT
end

function Utils.Table.DeepClone(t)
    local newT = {}

    for k, v in pairs(t) do
        if type(v) == 'table' then
            v = Utils.Table.DeepClone(v)
        end

        newT[k] = v
    end

    return newT
end

-- Merge all tables provided from varargs (...) into the first one.
function Utils.Table.Merge(t, ...)
    local args = { ... }

    if table.type(t) ~= 'array' then
        for i = 1, #args do
            local otherT = args[i]

            for k, v in pairs(otherT) do
                if type(v) == 'table' and type(t[k]) == 'table' then
                    Utils.Table.Merge(t[k], v)
                else
                    t[k] = v
                end
            end
        end

        return
    end

    for i = 1, #args do
        local otherT = args[i]

        for j = 1, #otherT do
            local v = otherT[j]
            if type(v) == 'table' and type(t[j]) == 'table' then
                Utils.Table.Merge(t[j], v)
            else
                t[j] = v
            end
        end
    end
end

-- Merge all tables provided into a new one.
function Utils.Table.Concat(t, ...)
    local args = { ... }
    local newT = Utils.Table.Clone(t)

    for i = 1, #args do
        local otherT = args[i]

        for j = 1, #otherT do
            newT[#newT + 1] = otherT[j]
        end
    end

    return newT
end

function Utils.Table.Append(t1, t2)
    table.move(t2, 1, #t2, #t1 + 1, t1)

    return t1
end

function Utils.Table.Join(t, sep)
    sep = sep or ","
    local str = ''

    for i = 1, #t do
        if i > 1 then
            str = str .. sep
        end

        str = str .. t[i]
    end

    return str
end

function Utils.Table.Sort(t, order)
    local keys = {}

    for k in pairs(t) do
        keys[#keys + 1] = k
    end

    if order then
        table.sort(keys, function(a, b)
            return order(t, a, b)
        end)
    else
        table.sort(keys)
    end

    local i = 0

    return function()
        i += 1

        if keys[i] then
            return keys[i], t[keys[i]]
        end
    end
end

function Utils.Table.Shuffle(t)
    local tLen = #t
    if tLen < 2 then
        return t
    end

    for i = tLen, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
end

function Utils.Table.PairsByKeys(t, f)
    local a = {}

    for n in pairs(t) do
        a[#a + 1] = n
    end

    table.sort(a, f)
    local i = 0

    local iter = function()
        i += 1

        if a[i] then
            return a[i], t[a[i]]
        end

        return nil
    end

    return iter
end

function Utils.Table.Keys(t)
    local keys = {}

    for k in pairs(t) do
        keys[#keys + 1] = k
    end

    return keys
end

function Utils.Table.Values(t)
    local values = {}

    for _, v in pairs(t) do
        values[#values + 1] = v
    end

    return values
end

function Utils.PackArgs(...)
    local args = {...}
    local argsLen = #args
    local argsPayload
    if argsLen > 0 then
        argsPayload = { L = argsLen }
        for i = 1, argsLen do
            argsPayload[tostring(i)] = args[i]
        end
    end
    return argsPayload
end

function Utils.UnpackArgs(argsPayload, dontUnpack)
    local args = {}
    for i = 1, argsPayload.L do
        args[i] = argsPayload[tostring(i)]
    end
    if dontUnpack then
        return args
    end
    return table.unpack(args)
end

function Utils.Table.GetReadOnlyRef(t, nested)
    return setmetatable({}, {
        __index = nested and function(_, k)
            local v = t[k]
            if type(v) == 'table' then
                return Utils.Table.GetReadOnlyRef(v, true)
            end
            return v
        end or t,
        __len = function(_)
            return #t
        end,
        __pairs = function(_)
            return pairs(t)
        end,
        __ipairs = function(_)
            return ipairs(t)
        end,
        __newindex = function(_, k, v)
            error("Attempt to modify a read-only table")
        end
    })
end

--[[
function Utils.Table.Dump(table, nb)
	if nb == nil then
		nb = 0
	end

	if type(table) == "table" then
		local s = ""

		for i = 1, nb + 1 do
			s = s .. "    "
		end

		s = "{\n"

		for k, v in pairs(table) do
			if type(k) ~= "number" then
				k = "'" .. k .. "'"
			end

			for i = 1, nb do
				s = s .. "    "
			end

			s = s .. "[" .. k .. "] = " .. Utils.Table.Dump(v, nb + 1) .. ",\n"
		end

		for i = 1, nb do
			s = s .. "    "
		end

		return s .. "}"
	else
		return tostring(table)
	end
end
]]

do
    local toStringTypeValues = {
        ["number"] = true,
        ["boolean"] = true,
        ["vector2"] = true,
        ["vector3"] = true,
        ["vector4"] = true,
        ["quat"] = true,
        ["function"] = true
    }

    local stringSerializer = nil

    function Utils.StringSerializer(val, name, spaceIndent, depth, ignoredValues)
        depth = depth or 0

        local tmp = string.rep(" ", depth)
        local typeVal = rawtype(val)

        if name then
            tmp = tmp .. name .. " = "
        end

        if typeVal == "table" then
            spaceIndent = spaceIndent or 2
            ignoredValues = ignoredValues or {}

            local valSize = 0
            local newIgnored = { [val] = true }

            for k, v in pairs(val) do
                if not ignoredValues[v] and k ~= "parent" then
                    valSize = valSize + 1

                    if rawtype(v) == "table" then
                        newIgnored[v] = true
                    end
                end
            end

            for k in pairs(ignoredValues) do
                newIgnored[k] = true
            end

            if valSize < 1 then
                tmp = tmp .. "{}"
            else
                tmp = tmp .. "{\n"
                local iteration = 0

                for k, v in pairs(val) do
                    if not ignoredValues[v] and k ~= "parent" then
                        iteration = iteration + 1
                        tmp = tmp .. stringSerializer(v, tostring(k), spaceIndent, depth + spaceIndent, newIgnored) .. (iteration < valSize and "," or "") .. "\n"
                    else
                        tmp = tmp .. string.rep(" ", depth + spaceIndent) .. " " .. k .. " = Seen value \n"
                    end
                end

                tmp = tmp .. string.rep(" ", depth) .. "}"
            end
        elseif toStringTypeValues[typeVal] then
            tmp = tmp .. tostring(val)
        elseif typeVal == "string" then
            tmp = tmp .. string.format("%q", val)
        else
            tmp = tmp .. "'[inserializeable datatype:" .. typeVal .. "]'"
        end

        return tmp
    end

    stringSerializer = Utils.StringSerializer
end

function Utils.GetDateFromString(dateStr) -- only supports dd/mm/yyyy
    local date = {}
    local day, month, year = dateStr:match("(%d+)[/](%d+)[/](%d+)")

    date.day = tonumber(day)
    date.month = tonumber(month)
    date.year = tonumber(year)

    return date
end

function Utils.GetBitFromBitPos(bits, bitPos)
    return 1 << (bitPos - 1)
end

function Utils.IsBitSet(bits, bit)
    return (bits & bit) == bit
end

function Utils.SetBit(bits, bit, state)
    return state and bits | bit or bits & ~bit
end

--- NOTE(YANN): This function can be misleading as it formats the coordinates to a string with 2 decimals, so it should not be used for precise coordinate identification but rather for grouping close coordinates together
---@param x number
---@param y number
---@param z number
---@return string
function Utils.CoordsToUniqueId(x, y, z)
    return ('%.2f:%.2f:%.2f'):format(x, y, z)
end

--- NOTE(YANN): This function rounds coordinates to the nearest integer before formatting. Two coordinates within ~0.5m of each other may produce the same ID. Use this when you need tolerance against small float differences (e.g. comparing a manually-entered config coord against GetEntityCoords output), but NOT when distinct objects can be less than 1m apart.
---@param x number
---@param y number
---@param z number
---@return string
function Utils.CoordsToPreciseUniqueId(x, y, z)
    return ('%.0f:%.0f:%.0f'):format(x, y, z)
end

---@param milliseconds number
---@return number
function Utils.FormatTimeToTimer(milliseconds)
    if (milliseconds <= 0) then return ('00:00') end

    local minutes = milliseconds / (1000 * 60)
    local seconds = (minutes - math.floor(minutes)) * 60
    return ('%02d:%02d'):format(math.floor(minutes), math.floor(seconds))
end

packagesLoaded = {}

function m_require(filePath, packageName)
    if packageName == nil then
        error("lua function 'require(" .. tostring(filePath) .. ")' is not implemented, you can try the alias needing 2 arguments")
    end
    if packagesLoaded[packageName] ~= nil then
        return packagesLoaded[packageName]
    end

    local code = LoadResourceFile(CURRENT_RESOURCE, filePath .. "/" .. packageName) -- lib/foo.bar

    if code == nil then
        code = LoadResourceFile(CURRENT_RESOURCE, filePath .. "/" .. packageName .. ".lua") -- lib/foo.bar.lua
    end

    if code == nil then
        error("Module " .. packageName .. " not found")
        return nil
    end

    local stub = "local __STUB = function(...)\n" .. code .. "\nend\n" .. "return __STUB('" .. packageName .. "')"
    local package = load(stub)()
    packagesLoaded[packageName] = package

    return package
end

function booleanToString(v)
    return v and 'true' or 'false'
end

function floatToString(v, maxDecimals)
    local formattedString = (("%." .. (maxDecimals or 2) .. "f"):format(v)):gsub("[.]", ",")
    return formattedString
end

function toboolean(v)
    return (type(v) == "boolean" and v) or (type(v) == "number" and v == 1) or (type(v) == "string" and (v == "true" or v == "1"))
end

tobool = toboolean

tointeger = math.tointeger
toint = tointeger

function tofloat(v)
    v = tonumber(v)
    return (v and (math.type(v) == "integer" and v + 0.0) or (math.type(v) == "float" and v)) or 0.0
end

function totable(v)
    if type(v) == "table" then
        return v
    elseif type(v) == "string" then
        return json.decode(v)
    elseif type(v) == "vector3" then
        return { x = v.x, y = v.y, z = v.z }
    end

    return {}
end

function vecToArray(v)
    local vType = type(v)
    if vType == "vector2" then
        return { v.x, v.y }
    elseif vType == "vector3" then
        return { v.x, v.y, v.z }
    elseif vType == "vector4" then
        return { v.x, v.y, v.z, v.w }
    end

    return nil
end

function arrayToVec(v)
    if type(v) == "table" then
        return vec(table.unpack(v))
    end

    return nil
end

function ujoaat(v)
    if type(v) ~= 'number' then
        v = GetHashKey(v)
    end

    return v < 0 and (v & 0xFFFFFFFF) or v
end

function normalizeHash(hash)
    return (hash & 0x80000000) == 0x80000000 and hash | 0xFFFFFFFF00000000 or hash
end

local origType = type
rawtype = origType
type = function(v)
    local res = origType(v)
    if res == 'table' then
        local meta = getmetatable(v) -- result could not be a table as of __metatable metamethod
        if origType(meta) == 'table' and meta.__type then
            return meta.__type
        end
    end
    return res
end

function isInstance(v)
    if origType(v) == 'table' then
        local meta = getmetatable(v) -- result could not be a table as of __metatable metamethod
        return origType(meta) == 'table' and meta.__type
    end
    return false
end
