--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CQTE : Module
local m = iAm('qte')

---@class SpamQTE : EventBase
local SpamQTE = {}
local __instance = {
    __index = SpamQTE,
    __type = 'SpamQTE'
}

--- Returns a new instance of SpamQTE.
---
--- @param control number
--- @param maxDuration number
--- @param target number | vector3
--- @return SpamQTE
function SpamQTE.New(control, maxDuration, target)
    ---@class SpamQTE : EventBase
    local self = setmetatable(EventBase(), __instance)

    self.control = control
    self.maxDuration = maxDuration
    self.target = target

    self.active = false
    self.progress = 0

    self:Render()

    return self
end

function SpamQTE:Render()
    SEED.Thread(function()
        local translatedKey = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(2, self.control, true))
        if not translatedKey then
            IO.Warn('QTE: Cannot get translated key')
            return
        end

        local rectZOffset <const> = 0.08
        local textCoords <const> = self.target == nil and vec2(0.5, 0.5) or vec2(0.0, 0.0)
        local rectCoords <const> = self.target == nil and vec2(0.5, 0.5 + rectZOffset) or vec2(0.0, rectZOffset)
        local rectWidth, rectHeight <const> = 0.1, 0.015
        local whiteColor <const> = { 230, 230, 230 }
        local progressColor <const> = { 242, 22, 62 }
        local progressWidthPerPress <const> = 0.005

        local currentProgressWidth = 0.0
        local lastUpdate = nil
        local startedTimer = GetGameTimer()

        self.active = true

        while self.active do
            local currentTimer = GetGameTimer()
            local drawOriginUpdated = false

            if self.target then
                if type(self.target) == 'vector3' then
                    SetDrawOrigin(self.target.x, self.target.y, self.target.z, 0)
                    drawOriginUpdated = true
                elseif type(self.target) == 'number' then
                    if DoesEntityExist(self.target) then
                        local entityCoords = GetEntityCoords(self.target)
                        SetDrawOrigin(entityCoords.x, entityCoords.y, entityCoords.z, 0)
                        drawOriginUpdated = true
                    else
                        ClearDrawOrigin()
                        self.active = false
                        return
                    end
                end
            end

            GAME.DrawText(translatedKey, textCoords, 0.8, 2, { whiteColor[1], whiteColor[2], whiteColor[3], 255 }, true)

            -- Base rectangle with borders
            DrawRect(rectCoords.x, rectCoords.y, rectWidth + 0.006, rectHeight + 0.01, 0, 0, 0, 255)
            DrawRect(rectCoords.x, rectCoords.y, rectWidth, rectHeight, whiteColor[1], whiteColor[2], whiteColor[3], 255)

            -- Progress rectangle
            DrawRect((rectCoords.x - rectWidth / 2) + (currentProgressWidth / 2), rectCoords.y, currentProgressWidth, 0.015, progressColor[1], progressColor[2], progressColor[3], 255)

            if drawOriginUpdated then
                ClearDrawOrigin()
            end

            -- Resistance
            if self.progress < 100 and lastUpdate and (currentTimer - lastUpdate) > 150 then
                lastUpdate = currentTimer

                if currentProgressWidth >= progressWidthPerPress then
                    currentProgressWidth -= progressWidthPerPress
                else
                    currentProgressWidth = 0.0
                end
            end

            -- Handle button press
            DisableControlAction(0, self.control, true)

            if self.progress < 100 and IsDisabledControlJustPressed(0, self.control) then
                lastUpdate = currentTimer

                if (currentProgressWidth + progressWidthPerPress) <= rectWidth then
                    currentProgressWidth += progressWidthPerPress
                    self.progress = currentProgressWidth / rectWidth * 100
                else
                    currentProgressWidth = rectWidth
                    self.progress = 100

                    SEED.SetTimeout(500, function()
                        self.active = false
                        self:emit('completed')
                    end)
                end
            end

            -- Handle max duration
            if self.maxDuration and self.progress < 100 and (currentTimer - startedTimer) > self.maxDuration then
                self.active = false
                self:emit('failed')
            end

            Wait(0)
        end

        self.active = false
    end)
end

function SpamQTE:IsActive()
    return self.active
end

function SpamQTE:Close()
    if not self.active then
        return
    end

    self.active = false
end

setmetatable(SpamQTE, {
    __index = EventBase,
    __call = function(self, ...)
        return SpamQTE.New(...)
    end
})

m.SpamQTE = SpamQTE