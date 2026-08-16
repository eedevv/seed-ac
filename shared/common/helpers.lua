--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--- Standard helpers for the multi-platform abstraction (see docs/api_inventory.md).
---
--- Used in `<side>/common/*.lua` and `<side>/classes/*.lua` files to declare
--- contracts that ERROR explicitly when a driver is missing for the current
--- platform. Three flavours are exposed so that `rg "SEED\.UnsupportedHelper"`
--- (or its siblings) instantly reveals which contracts are missing implementation
--- on which platform.

--- Returns a function that errors when called, identifying the missing helper
--- and (optionally) suggesting an alternative.
--- Use this for helpers that REQUIRE a driver implementation. Calling such a
--- helper without a driver is a programming bug, not a portability concern.
---@param name string The fully qualified name of the helper (e.g. 'SEED.SpawnPed')
---@param alternative? string Optional message describing what to use instead
---@return fun(...): nil
function SEED.UnsupportedHelper(name, alternative)
    return function()
        error(('%s is not supported on %s. %s'):format(
            name, GAMENAME, alternative or 'no alternative provided'
        ), 2)
    end
end

--- Returns a function that warns once on first call (then stays silent), and
--- otherwise does nothing. Use this for helpers that SHOULD have a driver but
--- can degrade gracefully.
---@param name string
---@return fun(...): nil
function SEED.NoopWithWarning(name)
    local warned = false
    return function()
        if not warned then
            IO.Warn(('%s is a no-op on %s'):format(name, GAMENAME))
            warned = true
        end
    end
end

--- A truly silent no-op. Use this for cosmetic helpers whose absence is
--- intentional and never matters.
function SEED.Noop() end

--- Picks the first non-nil platform-specific implementation. Mostly useful in
--- `<side>/common/*.lua` when a contract has a single trivial cross-platform
--- impl that can be inlined right next to the LSP annotations.
---
---@param impls table<string, function> Mapping from GAMENAME to impl
---@return function selected
function SEED.PickByPlatform(impls)
    local impl = impls[GAMENAME] or impls.default
    assert(impl, ('SEED.PickByPlatform: no impl for %s and no default provided'):format(GAMENAME))
    return impl
end
