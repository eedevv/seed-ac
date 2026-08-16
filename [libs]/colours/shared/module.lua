--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHColours : Module
local m = iAm("colours")

--- @param colourIndex number
--- @return Colour
function m.GetColour(colourIndex)
    local colourCfg <const> = m.ColoursData[colourIndex]
    if not colourCfg then
        return
    end
    return m.Colour(
        colourCfg.label,
        colourCfg.rageFormat,
        colourCfg.consoleFormat,
        colourCfg.blipColour,
        colourCfg.rgbFormat, 
        colourIndex
    )
end

--- @return number[]
function m.GetAvailableColoursAsArray()
    local colours = {}
    for _, index in pairs(m.Colours) do
        colours[#colours + 1] = index
    end
    table.sort(colours)
    return colours
end 