--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

IO = {}

local LOG_LEVELS <const> = {
    FATAL = -2,
    ERROR = -1,
    WARN = 0, -- you are not supposed to go below WARN
    INFO = 1,
    DEBUG = 2,
    TRACE = 3
}

local IS_NANOS = Package and Package.Require

local DEFAULT_LOG_LEVEL <const> = LOG_LEVELS.INFO
local logLevel = DEFAULT_LOG_LEVEL

local ioLogLevelsByFns = {}

local nullString <const> = ""
local fallbackModuleName <const> = 'core'
local CHANNEL_NAME_WIDTH <const> = 20

local FNV_OFFSET_BASIS <const> = 2166136261
local FNV_PRIME <const> = 16777619

local MODULE_COLOR_PALETTE_OFFSET <const> = 3

---FNV-1a 32-bit string hash. Two ops per byte, well-studied avalanche on
---short inputs, and (more importantly here) consistently spreads typical
---kebab/snake-case identifiers across the low bits we use for color
---bucketing.
---@param s string
---@return integer
local function hashString(s)
    local hash = FNV_OFFSET_BASIS
    for i = 1, #s do
        hash = ((hash ~ s:byte(i)) * FNV_PRIME) & 0xFFFFFFFF
    end
    return hash
end

local colorize         ---@type fun(cfxCode: string): string
local defaultColor     ---@type string
local pickModuleColor  ---@type fun(moduleName: string): string

if IS_NANOS then
    -- Closest xterm-256 entry for each FiveM ^N color, used on nanos.
    local CFX_TO_ANSI256 <const> = {
        ['^0'] = 16,  ['^1'] = 196, ['^2'] = 46,
        ['^3'] = 226, ['^4'] = 21,  ['^5'] = 51,
        ['^6'] = 201, ['^7'] = 15,  ['^8'] = 208,
        ['^9'] = 248
    }

    colorize = function(cfxCode)
        return ('\27[38;5;%dm'):format(CFX_TO_ANSI256[cfxCode] or 15)
    end
    defaultColor = '\27[0m'

    -- xterm-256 sub-palette (indices 17..230): the 6x6x6 color cube minus
    -- near-black and grayscale rows. 214 distinct hues, deterministically
    -- mapped through `hashString` -> stable across restarts.
    local ANSI_COLOR_BASE <const> = 17
    local ANSI_COLOR_RANGE <const> = 231 - 17
    pickModuleColor = function(moduleName)
        local idx = (hashString(moduleName) + MODULE_COLOR_PALETTE_OFFSET) % ANSI_COLOR_RANGE
        return ('\27[38;5;%dm'):format(idx + ANSI_COLOR_BASE)
    end

    if Server then
        local svSettings = Server.GetCustomSettings()
        logLevel = svSettings.seed_logLevel or DEFAULT_LOG_LEVEL
        Server.SetValue('seed_logLevel', tostring(logLevel), true)

        local overrideLogLevel = tonumber(svSettings.seed_overrideLogLevel)
        if overrideLogLevel then
            logLevel = overrideLogLevel
        end
    else
        logLevel = tonumber(Client.GetValue('seed_logLevel')) or DEFAULT_LOG_LEVEL

        local overrideLogLevel = tonumber(Client.GetValue('seed_overrideLogLevel'))
        if overrideLogLevel then
            logLevel = overrideLogLevel
        end
    end
else
    colorize = function(cfxCode)
        return cfxCode
    end
    defaultColor = '^7'

    -- ^1..^9 minus ^0 (invisible on dark consoles) and ^7 (default color,
    -- indistinguishable from plain text). 8 distinct codes; same hash, same
    -- color across restarts.
    local moduleColors <const> = { '^1', '^2', '^3', '^4', '^5', '^6', '^8', '^9' }
    local moduleColorsCount <const> = #moduleColors
    pickModuleColor = function(moduleName)
        local idx = (hashString(moduleName) + MODULE_COLOR_PALETTE_OFFSET) % moduleColorsCount
        return moduleColors[idx + 1]
    end

    logLevel = GetConvarInt('seed_logLevel', DEFAULT_LOG_LEVEL)

    if IsDuplicityVersion() and logLevel == DEFAULT_LOG_LEVEL then
        SetConvar('seed_logLevel', tostring(DEFAULT_LOG_LEVEL))
    end

    local overrideLogLevel = tonumber(GetConvar('seed_overrideLogLevel', ''))
    if overrideLogLevel then
        logLevel = overrideLogLevel
    end

    AddConvarChangeListener('seed_logLevel', function(conVarName, reserved)
        if not overrideLogLevel then
            logLevel = GetConvarInt('seed_logLevel', DEFAULT_LOG_LEVEL)
        end
    end)

    AddConvarChangeListener('seed_overrideLogLevel', function(conVarName, reserved)
        overrideLogLevel = tonumber(GetConvar('seed_overrideLogLevel', ''))
        if overrideLogLevel then
            logLevel = overrideLogLevel
        else
            logLevel = GetConvarInt('seed_logLevel', DEFAULT_LOG_LEVEL)
        end
    end)
end

local prefixByModuleName = {}

---@param moduleName string
---@return string
local function getPaddedModulePrefix(moduleName)
    local cached = prefixByModuleName[moduleName]
    if cached then
        return cached
    end

    local truncated = moduleName
    if #truncated > CHANNEL_NAME_WIDTH then
        truncated = truncated:sub(1, CHANNEL_NAME_WIDTH)
    end

    local padding = (' '):rep(CHANNEL_NAME_WIDTH - #truncated)
    local prefix = pickModuleColor(truncated) .. '[' .. padding .. truncated .. ']' .. defaultColor .. ' '

    prefixByModuleName[moduleName] = prefix
    return prefix
end

---@param name string
---@param level number
---@param color string
---@return function
local function makeIoFunction(name, level, color, outFn)
    outFn = outFn or print
    local isError = outFn == error
    local firstConsoleMsgFmt = colorize(color) .. name .. ": " .. defaultColor

    local ioFn = function(...)
        if logLevel < level then
            return
        end

        local prefix = nullString
        if not isError and Modules then
            local moduleName = Modules.GetCallerModuleName(2) or fallbackModuleName
            prefix = getPaddedModulePrefix(moduleName) .. firstConsoleMsgFmt
        end

        local args = { ... }
        for i = 1, #args do
            if i == 1 then
                args[i] = prefix .. tostring(args[i]) .. defaultColor
            else
                if args[i] ~= nil then
                    args[i] = tostring(args[i]) .. defaultColor
                end
            end
        end

        outFn(table.unpack(args))
    end

    ioLogLevelsByFns[ioFn] = level
    return ioFn
end

IO.Trace = makeIoFunction("trace", LOG_LEVELS.TRACE, "^6", nil)
IO.Debug = makeIoFunction("debug", LOG_LEVELS.DEBUG, "^6", nil)
IO.Info = makeIoFunction(" info", LOG_LEVELS.INFO, "^5", nil)
IO.Warn = makeIoFunction(" warn", LOG_LEVELS.WARN, "^3", nil)
IO.Error = makeIoFunction("error", LOG_LEVELS.ERROR, "^1", error)
IO.Fatal = makeIoFunction("fatal", LOG_LEVELS.FATAL, "^1", error)

IO.WillDisplay = function(ioFn)
    return logLevel >= ioLogLevelsByFns[ioFn]
end