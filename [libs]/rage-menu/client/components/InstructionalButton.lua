--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CRageMenu : Module
local m = iAm('rage-menu')

--- @class InstructionalButtonUI
local InstructionalButtonUI = {}
local __instance = {
    __index = InstructionalButtonUI,
    __type = "InstructionalButtonUI"
}

local uiStack = {}

---@param scaleform? string
---@return InstructionalButtonUI
function InstructionalButtonUI.New(scaleform)
    local self = setmetatable({}, __instance)

    self.scaleform = RequestScaleformMovie(scaleform or "INSTRUCTIONAL_BUTTONS")
    self.display = false
    self.color = { 0, 0, 0, 80 }
    self.items = {}

    return self
end

---@param name string
---@param control number https://docs.fivem.net/docs/game-references/controls/
---@return table
function InstructionalButtonUI:Add(name, control, idx)
    local button = { name = name, control = control }

    if idx then
        table.insert(self.items, idx, button)
    else
        self.items[#self.items + 1] = button
    end

    return button
end

---@param button table
---@param name string
function InstructionalButtonUI:SetButtonName(button, name)
    button.name = name
end

---@param name string
---@param control number
function InstructionalButtonUI:Remove(name, control)
    for i = #self.items, 1, -1 do
        local item = self.items[i]

        if (name == nil or item.name == name) and (control == nil or item.control == control) then
            table.remove(self.items, i)
        end
    end
end

function InstructionalButtonUI:RemoveAll()
    table.wipe(self.items)
end

---@param r number
---@param g number
---@param b number
---@param a number
---@return table
function InstructionalButtonUI:UpdateBackground(r, g, b, a)
    self.color = { r, g, b, a }
    return self.color
end

---@param bool boolean
---@return boolean
function InstructionalButtonUI:Visible(bool)
    self.display = bool
    return self.display
end

function InstructionalButtonUI:Refresh()
    for i = 1, #uiStack do
        if self == uiStack[i] then
            table.remove(uiStack, i)
            break
        end
    end

    uiStack[#uiStack + 1] = self

    BeginScaleformMovieMethod(self.scaleform, "CLEAR_ALL")
    EndScaleformMovieMethod()

    BeginScaleformMovieMethod(self.scaleform, "TOGGLE_MOUSE_BUTTONS")
    ScaleformMovieMethodAddParamInt(0)
    EndScaleformMovieMethod()

    BeginScaleformMovieMethod(self.scaleform, "SET_BACKGROUND_COLOUR")
    ScaleformMovieMethodAddParamInt(self.color[1])
    ScaleformMovieMethodAddParamInt(self.color[2])
    ScaleformMovieMethodAddParamInt(self.color[3])
    ScaleformMovieMethodAddParamInt(self.color[4])
    EndScaleformMovieMethod()

    BeginScaleformMovieMethod(self.scaleform, "CREATE_CONTAINER")
    EndScaleformMovieMethod()

    for i = 1, #self.items, 1 do
        local item = self.items[i]

        if item then
            BeginScaleformMovieMethod(self.scaleform, "SET_DATA_SLOT")
            ScaleformMovieMethodAddParamInt(i - 1)
            if type(item.control) == 'number' then
                ScaleformMovieMethodAddParamPlayerNameString(GetControlInstructionalButton(0, item.control, true))
            else
                local controlNames = ('%s%%%s'):format(GetControlInstructionalButton(0, item.control[2], true), GetControlInstructionalButton(0, item.control[1], true))
                ScaleformMovieMethodAddParamPlayerNameString(controlNames)
            end

            ScaleformMovieMethodAddParamTextureNameString(item.name)
            EndScaleformMovieMethod()
        end
    end

    BeginScaleformMovieMethod(self.scaleform, "DRAW_INSTRUCTIONAL_BUTTONS")
    ScaleformMovieMethodAddParamInt(-1)
    EndScaleformMovieMethod()
end

function InstructionalButtonUI:Draw()
    if #self.items > 0 and self.display then
        DrawScaleformMovieFullscreen(self.scaleform, 255, 255, 255, 255)
    end
end

function InstructionalButtonUI:Destroy()
    local uiStackLen = #uiStack

    for i = 1, uiStackLen do
        if self == uiStack[i] then
            table.remove(uiStack, i)

            if i == uiStackLen then
                BeginScaleformMovieMethod(self.scaleform, "CLEAR_ALL")
                EndScaleformMovieMethod()
            end

            break
        end
    end

    self.display = false
    table.wipe(self.items)
end

m.InstructionalButton = InstructionalButtonUI
