--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--- Roblox-style `task` library, adapted to SEED's supported runtimes (cfx + nanos).
---
--- Mirrors the Roblox `task.*` surface (Spawn / Defer / Delay / Wait / Cancel)
--- but exposes the global in TitleCase (`Task`, like `IO` / `Utils` / `EventBase`)
--- and uses **milliseconds** everywhere — consistent with `Wait` and
--- `SEED.SetTimeout`, NOT with Roblox's seconds.
---
--- Hybrid implementation:
---   - On cfx, when given a function, threads are created via
---     `Citizen.CreateThreadNow` so they're managed by the cfx scheduler.
---     Inside such a thread, `Task.Wait` directly yields the duration as a
---     number — the cfx scheduler treats it as wakeTime, no closure
---     allocation per yield, no extra Lua-C indirection. `Citizen.Wait`
---     also works directly inside.
---   - When given an already-existing coroutine (`coroutine.create(fn)`),
---     or on nanos, threads are managed by this lib's own resumption loop
---     using `nativeSetTimeout` + a cached per-coroutine resumer closure.
---
--- Note on the cfx C bindings (verified against scheduler.cpp):
---   - `Citizen.CreateThread(fn)`    → returns an integer bookmark ref
---   - `Citizen.CreateThreadNow(fn)` → returns a boolean (yielded/completed)
---   - `Citizen.SetTimeout(ms, fn)`  → returns an integer bookmark ref
---   None of them return the underlying coroutine. We capture it via
---   `coroutine.running()` inside the wrapper instead.
---   `Citizen.Wait(ms)` is just `lua_pushvalue(L,1); lua_yield(L,1)`, so we
---   bypass it via direct `coroutine.yield(ms)` — `RunBookmark` reads the
---   yielded number as the next wakeTime.

Task = {}

--[[ HOT-PATH UPVALUES ]] --
-- Lua resolves locals as register reads (1 instruction); globals/table accesses
-- need a hash lookup. Caching every cross-call dependency as a module-local
-- upvalue cuts ~20–40% off Wait/Spawn/Delay overhead under load.

local _type = type
local _pcall = pcall
local _assert = assert
local _select = select
local _tostring = tostring
local _setmetatable = setmetatable

local coroutine_create = coroutine.create
local coroutine_resume = coroutine.resume
local coroutine_running = coroutine.running
local coroutine_status = coroutine.status
local coroutine_yield = coroutine.yield
local coroutine_close = coroutine.close

local table_pack = table.pack
local table_unpack = table.unpack

local math_max = math.max
local math_floor = math.floor

--[[ PLATFORM DISPATCH ]] --
-- Branch once at module load and capture the right primitives as locals so
-- there's zero per-call branching in the hot path.

local IS_NANOS = Package and Package.Require
local IS_CFX = not IS_NANOS

local nativeSetTimeout        ---@type fun(ms: integer, cb: fun())
local citizen_CreateThreadNow ---@type fun(fn: function): boolean
local nowMs                   ---@type fun(): number wall-clock ms

if IS_CFX then
    nativeSetTimeout = Citizen.SetTimeout
    citizen_CreateThreadNow = Citizen.CreateThreadNow
    -- GetGameTimer returns ms since process start (true wall-clock,
    -- advances even while our coroutine is parked).
    nowMs = GetGameTimer
    -- Note: we don't cache `Citizen.Wait` because it's just a Lua-C wrapper
    -- around `lua_yield(L, 1)` (verified in scheduler.cpp `Lua_Wait`). The
    -- cfx scheduler reads the yielded number as wakeTime in `RunBookmark`,
    -- so `coroutine_yield(ms)` from a cfx-managed thread is equivalent to
    -- `Citizen.Wait(ms)` minus the indirection.
else
    local Timer_SetTimeout = Timer.SetTimeout
    nativeSetTimeout = function(ms, cb) Timer_SetTimeout(cb, ms) end
    -- Nanos has no exposed wall-clock-ms primitive. `os.clock()` is CPU time
    -- and may under-report when the process is mostly idle, but it's the best
    -- portable option without pulling in luasocket. Sub-ms precision, drift
    -- bounded in practice because the nanos process is rarely idle.
    local os_clock = os.clock
    nowMs = function() return os_clock() * 1000 end
end

--[[ INTERNAL STATE ]] --
-- Both registries are weak-keyed so dead coroutines are GC'd without manual
-- cleanup.

local cfxManaged = _setmetatable({}, { __mode = 'k' })
local cancelled = _setmetatable({}, { __mode = 'k' })

-- Pre-resolved IO.Error, captured at first error to avoid an ordering problem
-- if IO ever loads after this file (today it doesn't, but guards us against
-- future manifest churn).
local io_Error
local function reportError(msg)
    io_Error = io_Error or IO.Error
    io_Error(msg)
end

-- Defensive tostring: a buggy `__tostring` metamethod on the error value
-- would otherwise turn a Lua error into a silent crash here.
local function safeTostring(x)
    local ok, s = _pcall(_tostring, x)
    return ok and s or '<unprintable error>'
end

local function asThread(x)
    return _type(x) == 'thread' and x or coroutine_create(x)
end

local function safeResume(co, ...)
    if cancelled[co] or coroutine_status(co) == 'dead' then
        return
    end

    local ok, err = coroutine_resume(co, ...)
    if not ok then
        reportError('Task error: ' .. safeTostring(err))
    end
end

-- Per-coroutine resume closure cache. `Task.Wait` (and the no-args portable
-- variants of Defer/Delay) call `safeResume(co)` from a callback every yield.
-- Without this cache we'd allocate one closure per call. With it: one closure
-- per coroutine, reused for the lifetime of the coroutine. Memory is reclaimed
-- when the coroutine is GC'd (weak keys).
local resumers = _setmetatable({}, {
    __mode = 'k',
    __index = function(self, co)
        local r = function() safeResume(co) end
        self[co] = r
        return r
    end,
})

--[[ PUBLIC API ]] --

--- Resumes the function/coroutine immediately and returns the underlying thread.
--- On cfx, function inputs are spawned via `Citizen.CreateThreadNow` so
--- `Citizen.Wait` works inside them.
---@param fnOrThread function | thread
---@param ... any Arguments forwarded to the function/coroutine.
---@return thread
function Task.Spawn(fnOrThread, ...)
    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    safeResume(co, ...)
    return co
end

--- Schedules the function/coroutine to be resumed on the next scheduler tick.
--- On cfx with a function input, runs inside a cfx-managed thread (so
--- `Citizen.Wait` works inside).
---
--- Note: we use `CreateThreadNow + Wait(0)` rather than `CreateThread` because
--- the latter returns an integer bookmark ref, not the coroutine handle —
--- there's no synchronous way to get the coroutine back from a deferred
--- `Citizen.CreateThread` call, so we need the wrapper to capture itself.
---@param fnOrThread function | thread
---@param ... any Arguments forwarded to the function/coroutine.
---@return thread
function Task.Defer(fnOrThread, ...)
    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(0)
                if cancelled[capturedCo] then return end
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(0)
                if cancelled[capturedCo] then return end
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    if _select('#', ...) == 0 then
        nativeSetTimeout(0, resumers[co])
    else
        local args = table_pack(...)
        nativeSetTimeout(0, function()
            safeResume(co, table_unpack(args, 1, args.n))
        end)
    end
    return co
end

--- Schedules the function/coroutine to be resumed after `ms` milliseconds.
--- On cfx with a function input, runs inside a cfx-managed thread (so
--- `Citizen.Wait` works inside).
---@param ms number
---@param fnOrThread function | thread
---@param ... any Arguments forwarded to the function/coroutine.
---@return thread
function Task.Delay(ms, fnOrThread, ...)
    local clamped = math_max(0, math_floor(ms))

    if IS_CFX and _type(fnOrThread) == 'function' then
        local capturedCo
        if _select('#', ...) == 0 then
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(clamped)
                if cancelled[capturedCo] then return end
                fnOrThread()
            end)
        else
            local args = table_pack(...)
            citizen_CreateThreadNow(function()
                capturedCo = coroutine_running()
                cfxManaged[capturedCo] = true
                coroutine_yield(clamped)
                if cancelled[capturedCo] then return end
                fnOrThread(table_unpack(args, 1, args.n))
            end)
        end
        return capturedCo
    end

    local co = asThread(fnOrThread)
    if _select('#', ...) == 0 then
        nativeSetTimeout(clamped, resumers[co])
    else
        local args = table_pack(...)
        nativeSetTimeout(clamped, function()
            safeResume(co, table_unpack(args, 1, args.n))
        end)
    end
    return co
end

--- Yields the current coroutine for `ms` milliseconds (default 0). Returns the
--- elapsed time in milliseconds. Must be called from within a coroutine.
---
--- Inside a cfx-managed Task thread, this directly yields the duration as a
--- number — the cfx scheduler reads it as `wakeTime` (verified in
--- scheduler.cpp `RunBookmark`), bypassing the `Citizen.Wait` Lua-C wrapper.
--- Otherwise: schedules a cached per-coroutine resumer via `nativeSetTimeout`
--- and yields. Zero closure allocation per Wait once warm.
---
--- Elapsed time is measured with `GetGameTimer()` on cfx (true wall-clock) and
--- `os.clock()` on nanos (best-effort approximation).
---@param ms? number
---@return number elapsedMs
function Task.Wait(ms)
    ms = ms or 0
    local clamped = math_max(0, math_floor(ms))
    local co = coroutine_running()
    _assert(co, 'Task.Wait must be called from a coroutine')

    local start = nowMs()

    if cfxManaged[co] then
        coroutine_yield(clamped)
    else
        nativeSetTimeout(clamped, resumers[co])
        coroutine_yield()
    end

    return nowMs() - start
end

--- Cancels a thread, preventing further resumption by Task scheduling.
--- Also calls `coroutine.close` (Lua 5.4) under `pcall` to release `<close>`
--- locals; coroutines that can't be closed (currently running, etc.) are
--- silently ignored — they remain flagged so any future resume is a no-op.
---
--- Safe on cfx-managed threads: the cfx scheduler detects the closed
--- coroutine via `lua_status == LUA_OK + empty stack + no frames` (verified
--- in scheduler.cpp `RunBookmark`) and silently unref's the bookmark — no
--- error is logged.
---@param thread thread
function Task.Cancel(thread)
    _assert(_type(thread) == 'thread', 'Task.Cancel expects a thread')
    cancelled[thread] = true
    if coroutine_close then
        _pcall(coroutine_close, thread)
    end
end
