--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class SHColours : Module
local m = iAm("colours")

m.Colours = {
    White = 1,
    Red = 2,
    Green = 3,
    Yellow = 4,
    Blue = 5,
    Purple = 6,
    Orange = 7,
    Grey = 8,
    DarkGrey = 9,
    Black = 10
}

m.ColoursData = {
    [m.Colours.White] = {
        label = "Blanc",
        consoleFormat = "^7",
        rageFormat = "~s~",
        rgbFormat = {r = 255, g = 255, b = 255},
        blipColour = 0
    },
    [m.Colours.Red] = {
        label = "Rouge",
        consoleFormat = "^1",
        rageFormat = "~r~",
        rgbFormat = {r = 255, g = 0, b = 0},
        blipColour = 1
    },
    [m.Colours.Green] = {
        label = "Vert",
        consoleFormat = "^2",
        rageFormat = "~g~",
        rgbFormat = {r = 0, g = 255, b = 0},
        blipColour = 2
    },
    [m.Colours.Yellow] = {
        label = "Jaune",
        consoleFormat = "^3",
        rageFormat = "~y~",
        rgbFormat = {r = 255, g = 255, b = 0},
        blipColour = 5
    },
    [m.Colours.Blue] = {
        label = "Bleu",
        consoleFormat = "^4",
        rageFormat = "~b~",
        rgbFormat = {r = 0, g = 0, b = 255},
        blipColour = 3
    },
    [m.Colours.Purple] = {
        label = "Violet",
        consoleFormat = "^5",
        rageFormat = "~p~",
        rgbFormat = {r = 255, g = 0, b = 255},
        blipColour = 7
    },
    [m.Colours.Orange] = {
        label = "Orange",
        consoleFormat = "^8",
        rageFormat = "~o~",
        rgbFormat = {r = 255, g = 165, b = 0},
        blipColour = 17
    },
    [m.Colours.Grey] = {
        label = "Gris",
        consoleFormat = "^9",
        rageFormat = "~c~",
        rgbFormat = {r = 128, g = 128, b = 128},
        blipColour = 62
    },
    [m.Colours.DarkGrey] = {
        label = "Gris foncé",
        consoleFormat = "^9",
        rageFormat = "~m~",
        rgbFormat = {r = 64, g = 64, b = 64},
        blipColour = 55
    },
    [m.Colours.Black] = {
        label = "Noir",
        consoleFormat = "^9",
        rageFormat = "~u~",
        rgbFormat = {r = 0, g = 0, b = 0},
        blipColour = 40
    },
}