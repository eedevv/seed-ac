--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

-- Shared traversal helpers over parsed meta "node tables". A node is the
-- runtime-neutral representation of one XML element:
--
--     {
--         tag   = "Item",                     -- element name, always present
--         attrs = { type = "CWeaponInfo" },   -- attribute map, nil when empty
--         kids  = { node, node, ... },        -- child elements, nil when empty
--         text  = "WEAPON_PISTOL",            -- trimmed text content, nil when empty
--     }
--
-- The same node shape is produced by seed-breakout (etree, during
-- `bake-game-info`) and by the game runtime when it parses streamed addon
-- metas on the fly, so the format specs in shared/gameinfo/<gamename>/ run
-- unmodified in both. Must stay pure Lua 5.1-compatible (breakout embeds
-- gopher-lua) and free of any engine/runtime globals.

local lib = {}

-- Attribute of a node, e.g. lib.attr(item, 'type') -> "CWeaponInfo".
function lib.attr(node, name)
    local attrs = node and node.attrs
    return attrs and attrs[name] or nil
end

-- First child element with the given tag, or nil.
function lib.child(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            if kids[i].tag == tag then return kids[i] end
        end
    end
    return nil
end

-- All child elements with the given tag (all children when tag is nil).
function lib.children(node, tag)
    local out = {}
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if tag == nil or kid.tag == tag then out[#out + 1] = kid end
        end
    end
    return out
end

-- Text content of a node, e.g. <Name>WEAPON_PISTOL</Name> -> "WEAPON_PISTOL".
function lib.text(node)
    return node and node.text or nil
end

-- The helpers below are the extractors' hot path (a dozen-plus calls per
-- meta item, thousands of items per addon pack), so each inlines its
-- child-scan instead of composing lib.child/lib.attr/lib.text calls.

-- Text content of the first child with the given tag.
function lib.childText(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then return kid.text end
        end
    end
    return nil
end

-- `value` attribute of the first child with the given tag, as raw string:
-- <ClipSize value="12"/> -> "12".
function lib.value(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then
                local attrs = kid.attrs
                return attrs and attrs.value or nil
            end
        end
    end
    return nil
end

-- Numeric `value` attribute: <Damage value="26.0"/> -> 26.0. Nil when the
-- child or attribute is absent.
function lib.num(node, tag)
    return tonumber(lib.value(node, tag))
end

-- Boolean `value` attribute: <Default value="true"/> -> true.
function lib.boolean(node, tag)
    return lib.value(node, tag) == 'true'
end

-- `ref` attribute of the first child with the given tag:
-- <AmmoInfo ref="AMMO_PISTOL"/> -> "AMMO_PISTOL".
function lib.ref(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then
                local attrs = kid.attrs
                return attrs and attrs.ref or nil
            end
        end
    end
    return nil
end

return lib
