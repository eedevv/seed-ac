--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHColours : Module
local m = iAm("colours")
local CFG = m:CFG()

--- @class Colour
--- @field label string
--- @field rageFormat string
--- @field consoleFormat string
--- @field blipColour number
--- @field rgbFormat {r: number, g: number, b: number}
--- @field index number
local Colour = {}

local __instance = {
    __index = Colour,
    __type = "Colour"
}

--- @return Colour
--- @param label string
--- @param rageFormat string
--- @param consoleFormat string
--- @param blipColour number
--- @param rgbFormat {r: number, g: number, b: number}
--- @param index number
function Colour.New(label, rageFormat, consoleFormat, blipColour, rgbFormat, index)
    local self = setmetatable({}, __instance)
    self.label = label
    self.consoleFormat = consoleFormat
    self.rageFormat = rageFormat
    self.blipColour = blipColour
    self.rgbFormat = rgbFormat
    self.index = index
    return self
end

--- @return string
function Colour:AsHexFormat()
    if not self.rgbFormat then return end
    return ("#%02X%02X%02X"):format(self.rgbFormat.r, self.rgbFormat.g, self.rgbFormat.b)
end

if IS_SERVER then
    function Colour:GetClientData()
        return {
            label = self.label,
            consoleFormat = self.consoleFormat,
            rageFormat = self.rageFormat,
            blipColour = self.blipColour,
            rgbFormat = self.rgbFormat,
            index = self.index
        }
    end
end

setmetatable(Colour, {
    __index = Colour,
    __call = function(self, ...)
        return Colour.New(...)
    end
})

m.Colour = Colour