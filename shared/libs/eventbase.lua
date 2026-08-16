--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ EventBase Class ]]--
--- @class EventBase
EventBase = {}
local __instance = {
    __index = EventBase,
    __type = "EventBase"
} -- Metatable for instances

--- Return a new instance of EventBase.
---
--- @return EventBase
function EventBase.New()
    local self = setmetatable({}, __instance)

    self.listeners = {}

    return self
end

-- remove listener without mutating preventing us from emitting in reversal order or doing mutex way
function EventBase:removeListener(name, fn)
    if not self.listeners[name] then
        return
    end

    local listeners = self.listeners[name]
    local _listeners, _count = { idTracker = listeners.idTracker }, 0

    for i = 1, #listeners do
        local listener = listeners[i]

        if listener.fn ~= fn then
            _count += 1
            _listeners[_count] = listener
        end
    end

    self.listeners[name] = _listeners

    return self
end

function EventBase:removeListeners(name)
    self.listeners[name] = nil
    return self
end

function EventBase:removeAllListeners()
    self.listeners = {}
    return self
end

local function eventBaseOnInternal(self, name, fn)
    local listeners = self.listeners[name]
    if not listeners then
        listeners = { idTracker = 0 }
        self.listeners[name] = listeners
    end

    listeners.idTracker = listeners.idTracker < 0xFFFF and listeners.idTracker + 1 or 1
    local id = listeners.idTracker

    local listener = { id = id, fn = fn }
    listeners[#listeners + 1] = listener

    return listener
end

function EventBase:on(name, fn)
    eventBaseOnInternal(self, name, fn)
    return self
end

function EventBase:once(name, fn)
    eventBaseOnInternal(self, name, fn).once = true
    return self
end

function EventBase:emitSync(name, ...)
    if not self.listeners[name] then
        return
    end

    local listeners = self.listeners[name]

    for i = 1, #listeners do
        local listener = listeners[i]

        if listener.once then
            self:removeListener(name, listener.fn)
        end

        listener.fn(...)
    end

    return self
end

local function removeListenersInternal(self, listeners, fns)
    local _listeners, _count = { idTracker = listeners.idTracker }, 0

    for i = 1, #listeners do
        local listener = listeners[i]

        if not fns[listener.fn] then
            _count += 1
            _listeners[_count] = listener
        end
    end

    return _listeners
end

function EventBase:emit(name, ...)
    if not self.listeners[name] then
        return
    end

    local listeners = self.listeners[name]
    local hadFnsToDelete = false
    local fnsToDelete = {}
    local args = { ... }

    for i = 1, #listeners do
        Citizen.CreateThreadNow(function()
            local listener = listeners[i]

            if listener.once then
                hadFnsToDelete = true
                fnsToDelete[listener.fn] = true
            end

            listener.fn(table.unpack(args))
        end)
    end

    if hadFnsToDelete then
        self.listeners[name] = removeListenersInternal(self, listeners, fnsToDelete)
    end

    return self
end

setmetatable(EventBase, {
    __call = function(self, ...)
        return EventBase.New(...)
    end
})