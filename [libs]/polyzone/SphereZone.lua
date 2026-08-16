---@class CPolyzone : Module
local m = iAm("polyzone")

---@class SphereZone : PolyZone
local SphereZone = {}
-- Inherits from PolyZone
setmetatable(SphereZone, { __index = m.PolyZone })

function SphereZone:draw()
    local center = self.center
    local debugColor = self.debugColor
    local r, g, b = debugColor[1], debugColor[2], debugColor[3]
    local radius = self.radius
    -- Draw a sphere marker (type 28)
    DrawMarker(28, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, radius, radius, radius, r, g, b, 48, false, false, 2, nil, nil, false)
end

local function _initDebug(zone, options)
    if options.debugBlip then zone:addDebugBlip() end
    if not options.debugPoly then
        return
    end

    m:Thread(function()
        while not zone.destroyed do
            zone:draw()
            Wait(0)
        end
    end)
end

function SphereZone:new(center, radius, options)
    options = options or {}
    assert(type(center) == "vector3", "Center must be vector3 for SphereZone {center=" .. tostring(center) .. "}")
    local zone = {
        name = tostring(options.name) or nil,
        center = center,
        radius = radius + 0.0,
        debugPoly = options.debugPoly or false,
        debugColor = options.debugColor or { 0, 255, 0 },
        data = options.data or {},
        isSphereZone = true,
    }
    setmetatable(zone, self)
    self.__index = self
    return zone
end

function SphereZone:Create(center, radius, options)
    local zone = SphereZone:new(center, radius, options)
    _initDebug(zone, options)
    return zone
end

function SphereZone:isPointInside(point)
    if self.destroyed then
        IO.Warn(('Called isPointInside on destroyed zone {name=%s}'):format(self.name))
        return false
    end

    local center = self.center
    local radius = self.radius

    -- 3D distance check for sphere
    return #(point - center) < radius
end

function SphereZone:getRadius()
    return self.radius
end

function SphereZone:setRadius(radius)
    if not radius or radius == self.radius then
        return
    end
    self.radius = radius
end

function SphereZone:getCenter()
    return self.center
end

function SphereZone:setCenter(center)
    if not center or center == self.center then
        return
    end
    self.center = center
end

m.SphereZone = SphereZone
