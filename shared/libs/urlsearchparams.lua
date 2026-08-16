--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ URLSearchParams Class ]]--
--- @class URLSearchParams
URLSearchParams = {}
local __instance = {
    __index = URLSearchParams,
    __type = "URLSearchParams"
} -- Metatable for instances

-- Constants
local CHAR = {
    NULL = string.char(0),
    PLUS = "+",
    SPACE = " ",
    EQUAL = "=",
    QUESTION = "?",
    AMPERSAND = "&",
    SEMICOLON = ";"
}

-- Pattern de séparation pour la query string
local PAIR_PATTERN = "[^" .. CHAR.AMPERSAND .. CHAR.SEMICOLON .. "]+"

--- Encode une chaîne pour les paramètres de recherche URL
--- @param str string
--- @return string
local function specialEncode(str)
    -- Base encode avec encodeURIComponent
    local encoded = URI.EncodeComponent(str)

    -- Convertit les espaces encodés en +
    encoded = encoded:gsub("%%20", "+")

    -- Assure que ! ' ( ) ~ restent encodés
    encoded = encoded:gsub("!", "%%21")
    encoded = encoded:gsub("'", "%%27")
    encoded = encoded:gsub("%(", "%%28")
    encoded = encoded:gsub("%)", "%%29")
    encoded = encoded:gsub("~", "%%7E")

    -- Traite le caractère NULL s'il est présent
    if str:find(CHAR.NULL) then
        encoded = encoded:gsub(CHAR.NULL, "%%00")
    end

    return encoded
end

--- Parse une paire clé-valeur d'une query string
--- @param pair string
--- @return string key
--- @return string value
local function parsePair(pair)
    local key, value = pair:match("^([^=]*)(=?.*)$")

    -- Décode la clé
    key = key:gsub(CHAR.PLUS, CHAR.SPACE)
    key = URI.DecodeComponent(key)

    -- Décode la valeur
    if value == "" then
        value = ""
    else
        value = value:sub(2)  -- Retire le = initial
        value = value:gsub(CHAR.PLUS, CHAR.SPACE)
        value = URI.DecodeComponent(value)
    end

    return key, value
end

--- Return a new instance of URLSearchParams.
---
--- @param init? string|table
--- @return URLSearchParams
function URLSearchParams.New(init)
    local self = setmetatable({}, __instance)

    self.pairs = {}

    if type(init) == "string" then
        self:parseQueryString(init)
    elseif type(init) == "table" then
        if init.pairs then
            self.pairs = init.pairs
        else
            for k, v in pairs(init) do
                self:append(k, v)
            end
        end
    end

    return self
end

--- Parse une query string
--- @param queryString string
function URLSearchParams:parseQueryString(queryString)
    if queryString:sub(1, 1) == CHAR.QUESTION then
        queryString = queryString:sub(2)
    end

    for pair in queryString:gmatch(PAIR_PATTERN) do
        local key, value = parsePair(pair)
        self:append(key, value)
    end
end

--- Ajoute une paire clé-valeur
--- @param key string
--- @param value any
function URLSearchParams:append(key, value)
    self.pairs[#self.pairs + 1] = { tostring(key), tostring(value) }
end

--- Retourne la représentation string des paramètres de recherche
--- @return string
function URLSearchParams:toString()
    local parts = {}

    for i = 1, #self.pairs do
        local pair = self.pairs[i]
        parts[i] = specialEncode(pair[1]) .. CHAR.EQUAL .. specialEncode(pair[2])
    end

    return table.concat(parts, CHAR.AMPERSAND)
end

--- Retourne toutes les paires clé-valeur
--- @return table<number, {string, string}>
function URLSearchParams:entries()
    return self.pairs
end

setmetatable(URLSearchParams, {
    __call = function(self, ...)
        return URLSearchParams.New(...)
    end
})

if DEV then
    function URLSearchParams.TEST()
        local tests = {
            {
                name = "Basic key-value pairs",
                fn = function()
                    local params = URLSearchParams("a=1&b=2")
                    assert(params:toString() == "a=1&b=2", "Basic key-value encoding failed")
                end
            },
            {
                name = "Special characters encoding",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test", "!'()~")
                    assert(params:toString() == "test=%21%27%28%29%7E",
                            "Special characters encoding failed: " .. params:toString())
                end
            },
            {
                name = "NULL terminator",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test", CHAR.NULL)
                    assert(params:toString() == "test=%00",
                            "NULL terminator encoding failed: " .. params:toString())
                end
            },
            {
                name = "Space to plus conversion",
                fn = function()
                    local params = URLSearchParams("q=hello world")
                    assert(params:toString() == "q=hello+world",
                            "Space to plus conversion failed: " .. params:toString())
                end
            },
            {
                name = "Multiple special characters",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test!", "hello~world")
                    assert(params:toString() == "test%21=hello%7Eworld",
                            "Multiple special characters failed: " .. params:toString())
                end
            },
            {
                name = "Mixed special and regular characters",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test!()", "hello ~ world")
                    assert(params:toString() == "test%21%28%29=hello+%7E+world",
                            "Mixed characters failed: " .. params:toString())
                end
            },
            {
                name = "Unicode with special characters",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test~", "こんにちは!")
                    local result = params:toString()
                    assert(result == "test%7E=%E3%81%93%E3%82%93%E3%81%AB%E3%81%A1%E3%81%AF%21",
                            "Unicode with special characters failed: " .. result)
                end
            },
            {
                name = "Special characters in encoded form",
                fn = function()
                    local params = URLSearchParams()
                    params:append("%21", "test")
                    assert(params:toString() == "%2521=test",
                            "Already encoded special characters failed: " .. params:toString())
                end
            },
            {
                name = "Mixed encoded and non-encoded",
                fn = function()
                    local params = URLSearchParams()
                    params:append("test%21!", "hello")
                    assert(params:toString() == "test%2521%21=hello",
                            "Mixed encoded status failed: " .. params:toString())
                end
            },
            {
                name = "Empty values",
                fn = function()
                    local params = URLSearchParams("empty=&blank")
                    assert(params:toString() == "empty=&blank=",
                            "Empty values failed: " .. params:toString())
                end
            }
        }

        print("\nRunning URLSearchParams tests:")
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