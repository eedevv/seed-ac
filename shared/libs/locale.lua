--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local LANGUAGE_FILE <const> = exports['i18n'].getLocaleFile()

function getCurrentLocale()
    return LANGUAGE_FILE
end

-- Translate string
---@param str string
function i18n(str, ...)
    local languageStr = LANGUAGE_FILE[str]
    if not languageStr then
        return ("Translation [%s] does not exist"):format(str)
    end

    return string.format(languageStr, ...)
end

-- Translate string first char uppercase
---@param str string
function i18nU(str, ...)
    return (i18n(str, ...):gsub('^%l', string.upper))
end