--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CQTE : Module
local m = iAm('qte')

---@class PrecisionQTE : EventBase
local PrecisionQTE = {}
local __instance = {
    __index = PrecisionQTE,
    __type = 'PrecisionQTE'
}

--- Returns a new instance of PrecisionQTE.
---
--- @param neededPresses number
--- @param maxDuration? number
--- @param aimZoneScale? number
--- @return PrecisionQTE
function PrecisionQTE.New(neededPresses, maxDuration, aimZoneScale)
    ---@class PrecisionQTE : EventBase
    local self = setmetatable(EventBase(), __instance)

    self.neededPresses = neededPresses or 1

    self.active = false
    self.completedTimes = 0
    self.control = 22
    self.aimZoneScale = (type(aimZoneScale) == 'number' and aimZoneScale > 0) and aimZoneScale or 1.0

    self:Render()

    if type(maxDuration) == 'number' and maxDuration > 0 then
        SEED.SetTimeout(maxDuration, function()
            if self:IsActive() then
                self:emit('failed')
                self.active = false
            end
        end)
    end

    return self
end

function PrecisionQTE:Render()
    SEED.Thread(function()
        local rectZOffset <const> = 0.05
        local textCoords <const> = vec2(0.5, 0.5)
        local rectCoords <const> = vec2(0.5, 0.5 + rectZOffset)
        local rectWidth, rectHeight <const> = 0.15, 0.015
        local whiteColor <const> = { 230, 230, 230 }
        local cursorColor <const> = { 242, 22, 62 }
        local aimZoneColor <const> = { 200, 200, 200 }
        local aimZoneWidth <const> = 0.015 * self.aimZoneScale
        local speedPerSecond <const> = 0.2
        local cursorWidth <const> = 0.0025

        local function getRandomAimZoneX()
            local safeZoneOffset = rectWidth / 10 -- Make sure that the zone will not be too close to the edges
            local minRectX = rectCoords.x - rectWidth / 2 + safeZoneOffset
            local maxRectZ = rectCoords.x + rectWidth / 2 - safeZoneOffset

            return math.random(math.floor(minRectX * 100), math.floor(maxRectZ * 100)) / 100
        end

        local aimZoneX = getRandomAimZoneX()

        local offset = 0.0
        local lastCompletedTimer = nil

        self.active = true

        while self.active do
            GAME.DrawText('ESPACE', textCoords, 0.5, 2, { whiteColor[1], whiteColor[2], whiteColor[3], 255 }, true)

            -- Base rectangle with borders
            DrawRect(rectCoords.x, rectCoords.y, rectWidth + 0.003, rectHeight + 0.006, 0, 0, 0, 255)

            local bgColor = whiteColor
            if lastCompletedTimer and GetGameTimer() - lastCompletedTimer < 150 then
                bgColor = { 170, 170, 170 }
            end

            DrawRect(rectCoords.x, rectCoords.y, rectWidth, rectHeight, bgColor[1], bgColor[2], bgColor[3], 255)

            -- Zone to aim
            DrawRect(aimZoneX, rectCoords.y, aimZoneWidth, 0.015, aimZoneColor[1], aimZoneColor[2], aimZoneColor[3], 255)

            -- Cursor
            local baseCursorX = rectCoords.x + (rectWidth / 2) - (aimZoneWidth / 2)
            local realCursorX = baseCursorX - offset
            DrawRect(realCursorX, rectCoords.y, cursorWidth, 0.015, cursorColor[1], cursorColor[2], cursorColor[3], 255)

            offset += speedPerSecond * GetFrameTime()

            if (realCursorX - (aimZoneWidth / 2)) <= (rectCoords.x - rectWidth / 2) then
                offset = 0.0
            end

            DisableControlAction(0, self.control, true)

            if IsDisabledControlJustPressed(0, self.control) then
                local cursorXBeginning = realCursorX - (cursorWidth / 2)
                local cursorXEnd = realCursorX + (cursorWidth / 2)
                local isInZone = cursorXBeginning < (aimZoneX + aimZoneWidth) and cursorXEnd > (aimZoneX - aimZoneWidth)

                if isInZone then
                    self.completedTimes += 1
                    lastCompletedTimer = GetGameTimer()
                    aimZoneX = getRandomAimZoneX()

                    if self.completedTimes >= self.neededPresses then
                        self:emit('completed')
                        self.active = false
                    end
                else
                    self:emit('failed')
                    self.active = false
                end
            end

            Wait(0)
        end

        self.active = false
    end)
end

function PrecisionQTE:IsActive()
    return self.active
end

function PrecisionQTE:Close()
    if not self.active then
        return
    end

    self.active = false
end

setmetatable(PrecisionQTE, {
    __index = EventBase,
    __call = function(self, ...)
        return PrecisionQTE.New(...)
    end
})

m.PrecisionQTE = PrecisionQTE
