--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

-- Runtime side of the gameinfo pipeline — the FiveM Lua counterpart of
-- seed-breakout's internal/gameinfo Go runner.
--
-- Where breakout bakes .dat blobs offline from the game install, this module
-- lets the runtime feed *streamed addon* meta XML (from other resources'
-- data_file declarations) through the exact same format specs
-- (shared/gameinfo/<GAMENAME>/*.lua), producing identical records:
--
--     local spec = GameInfo.LoadSpec('weapons')
--     if GameInfo.SpecConsumesRoot(spec, GameInfo.PeekRootTag(xml)) then
--         local root = GameInfo.ParseMeta(xml)
--         GameInfo.RunSpec(spec, root, ctx, onRecord)
--     end
--
-- The node contract fed to the spec extractors is the same as breakout's
-- etree converter: { tag, attrs, kids, text } with attrs/kids nil when
-- empty and text trimmed and only present on leaf nodes.

GameInfo = {}

--[[ XML -> node tables (purpose-built meta scanner) ]]

-- Hot path: at boot every addon resource's vehicle/weapon metas go through
-- here (carcols files alone reach ~800 KB), so this is a hand-rolled scanner
-- instead of a generic XML library — plain-text find() jumps between tags,
-- byte compares classify them, attribute tables are only allocated when a
-- tag actually carries attributes, and entity expansion only runs when a
-- value contains '&'. No handler indirection, no per-element closures.
--
-- Lenient like the game's own parser: hand-edited addon metas frequently
-- carry stray closing tags or miss some entirely. A close that matches
-- nothing on the stack is dropped; a close matching an outer element closes
-- the unclosed elements in between; end of document closes whatever is
-- still open. Comments, PIs, DOCTYPE and CDATA sections are skipped.
--
-- Known (and accepted) limitation vs a full parser: a literal '>' inside an
-- attribute value would end the tag early — game metas never do this.

local strfind = string.find
local strsub = string.sub
local strmatch = string.match
local strbyte = string.byte
local strgmatch = string.gmatch
local strgsub = string.gsub
local strchar = string.char

local XML_ENTITIES = {
    ['&lt;'] = '<',
    ['&gt;'] = '>',
    ['&amp;'] = '&',
    ['&quot;'] = '"',
    ['&apos;'] = "'"
}

--- Expands the five named XML entities and numeric character references.
--- Only called when the value is known to contain '&'.
---@param s string
---@return string
local function expandEntities(s)
    s = strgsub(s, '&%a+;', XML_ENTITIES)
    if strfind(s, '&#', 1, true) then
        s = strgsub(s, '&#x(%x+);', function(code)
            return strchar(tonumber(code, 16) % 256)
        end)
        s = strgsub(s, '&#(%d+);', function(code)
            return strchar(tonumber(code) % 256)
        end)
    end
    return s
end

--- Parses the attribute portion of a start tag into a table (nil when the
--- tag has none). Handles double and single quotes; greedy character-class
--- patterns only, no lazy backtracking.
---@param xml string
---@param from integer
---@param to integer
---@return table | nil
local function parseAttrs(xml, from, to)
    if from > to then
        return nil
    end

    -- Bounded '=' probe: attribute-less tags (every container element) bail
    -- on one memchr without allocating the substring below.
    local eq = strfind(xml, '=', from, true)
    if not eq or eq > to then
        return nil
    end

    local attrStr = strsub(xml, from, to)
    local attrs = nil

    if strfind(attrStr, '"', 1, true) then
        for k, v in strgmatch(attrStr, '([^%s=]+)%s*=%s*"([^"]*)"') do
            if strfind(v, '&', 1, true) then
                v = expandEntities(v)
            end
            attrs = attrs or {}
            attrs[k] = v
        end
    end

    if strfind(attrStr, "'", 1, true) then
        for k, v in strgmatch(attrStr, "([^%s=]+)%s*=%s*'([^']*)'") do
            if strfind(v, '&', 1, true) then
                v = expandEntities(v)
            end
            attrs = attrs or {}
            attrs[k] = v
        end
    end

    return attrs
end

--- Scans a meta XML document into a node-table tree:
--- { tag, attrs, kids, text } with attrs/kids nil when empty, text trimmed
--- and only present on leaf nodes (same contract as breakout's etree
--- converter).
---@param xml string
---@return table | nil rootNode
local function scanMeta(xml)
    local root = nil
    local stack = {}
    local top = 0
    local pos = 1

    -- True only while the innermost open element can still be a leaf (just
    -- opened, no child closed into it yet). Text runs anywhere else are
    -- discarded by the leaf-only contract, so their gap scans are skipped
    -- entirely — that's every post-close indentation run, i.e. half the
    -- document. Comments/PIs don't affect leafness and leave it untouched.
    local leafCandidate = false

    -- Pops the innermost open element into its parent (or the root slot).
    local function closeTop()
        local node = stack[top]
        stack[top] = nil
        top = top - 1

        -- Contract: text only on leaf nodes.
        if node.kids then
            node.text = nil
        end

        if top > 0 then
            local parent = stack[top]
            local kids = parent.kids
            if not kids then
                kids = {}
                parent.kids = kids
            end
            kids[#kids + 1] = node
        elseif not root then
            root = node
        end
    end

    while true do
        local lt = strfind(xml, '<', pos, true)
        if not lt then
            break
        end

        -- Text run between the previous tag and this one. The find can't
        -- overshoot: '<' itself is non-whitespace, so ws == lt means the
        -- run is pure indentation (the overwhelmingly common case).
        if leafCandidate and lt > pos then
            local ws = strfind(xml, '[^ \t\r\n]', pos)
            if ws < lt then
                local last = lt - 1
                local b = strbyte(xml, last)
                while b == 0x20 or b == 0x09 or b == 0x0D or b == 0x0A do
                    last = last - 1
                    b = strbyte(xml, last)
                end

                local text = strsub(xml, ws, last)
                if strfind(text, '&', 1, true) then
                    text = expandEntities(text)
                end

                local node = stack[top]
                node.text = node.text and (node.text .. text) or text
            end
        end

        local c = strbyte(xml, lt + 1)

        if c == 0x2F then -- '/': closing tag
            local gt = strfind(xml, '>', lt + 2, true)
            if not gt then
                break
            end

            leafCandidate = false

            -- Fast path: the close names the innermost open element (always,
            -- in well-formed metas). strsub of the known tag length + the
            -- interned-string compare beats a pattern match, and the
            -- delimiter byte check rejects tag-prefix false positives
            -- (</Item> vs <Items>).
            if top > 0 then
                local tag = stack[top].tag
                local afterTag = lt + 2 + #tag
                local nb = strbyte(xml, afterTag)

                if (nb == 0x3E or nb == 0x20 or nb == 0x09 or nb == 0x0D or nb == 0x0A)
                    and strsub(xml, lt + 2, afterTag - 1) == tag then
                    closeTop()
                else
                    -- Recovery: close over unclosed elements down to the
                    -- match, or drop the stray close entirely.
                    local name = strmatch(xml, '^%s*([^%s>]+)', lt + 2)
                    local matchAt = nil

                    if name then
                        for i = top, 1, -1 do
                            if stack[i].tag == name then
                                matchAt = i
                                break
                            end
                        end
                    end

                    if matchAt then
                        while top >= matchAt do
                            closeTop()
                        end
                    end
                end
            end

            pos = gt + 1
        elseif c == 0x3F then -- '?': declaration / processing instruction
            local _, stop = strfind(xml, '?>', lt + 2, true)
            if not stop then
                break
            end
            pos = stop + 1
        elseif c == 0x21 then -- '!': comment / CDATA / DOCTYPE
            local stop
            if strsub(xml, lt + 2, lt + 3) == '--' then
                _, stop = strfind(xml, '-->', lt + 4, true)
            elseif strsub(xml, lt + 2, lt + 8) == '[CDATA[' then
                _, stop = strfind(xml, ']]>', lt + 9, true)
            else
                stop = strfind(xml, '>', lt + 1, true)
            end
            if not stop then
                break
            end
            pos = stop + 1
        else -- start tag
            local gt = strfind(xml, '>', lt + 1, true)
            if not gt then
                break
            end

            local selfClosing = strbyte(xml, gt - 1) == 0x2F
            local name, afterName = strmatch(xml, '^([^%s/>]+)()', lt + 1)

            if name then
                local attrs = parseAttrs(xml, afterName, (selfClosing and gt - 2 or gt - 1))

                if selfClosing then
                    -- Appended directly: no stack round-trip for the
                    -- placeholder <Item /> nodes metas are full of. The
                    -- parent now has kids, so it can no longer be a leaf.
                    leafCandidate = false

                    local node = { tag = name, attrs = attrs }
                    if top > 0 then
                        local parent = stack[top]
                        local kids = parent.kids
                        if not kids then
                            kids = {}
                            parent.kids = kids
                        end
                        kids[#kids + 1] = node
                    elseif not root then
                        root = node
                    end
                else
                    leafCandidate = true
                    top = top + 1
                    stack[top] = { tag = name, attrs = attrs }
                end
            end

            pos = gt + 1
        end
    end

    -- Missing closing tags at end of document: close whatever is open.
    while top > 0 do
        closeTop()
    end

    return root
end

--- Name of the root element without parsing the document — skips the BOM,
--- the <?xml?> declaration, comments and DOCTYPE. Lets callers drop files
--- no spec section consumes before paying for a full parse.
---@param xml string
---@return string | nil
function GameInfo.PeekRootTag(xml)
    local pos = 1

    while true do
        local i = xml:find('<', pos, true)
        if not i then
            return nil
        end

        local nextChar = xml:sub(i + 1, i + 1)

        if nextChar == '?' then
            local _, stop = xml:find('?>', i + 2, true)
            if not stop then return nil end
            pos = stop + 1
        elseif nextChar == '!' then
            if xml:sub(i + 1, i + 3) == '!--' then
                local _, stop = xml:find('-->', i + 4, true)
                if not stop then return nil end
                pos = stop + 1
            else
                -- DOCTYPE or CDATA before the root: skip to the closing '>'.
                local stop = xml:find('>', i + 1, true)
                if not stop then return nil end
                pos = stop + 1
            end
        else
            return xml:match('^([%w_][%w_]*)', i + 1)
        end
    end
end

--- Parses a meta XML document into a node-table tree.
--- Lenient like the game's own parser: a UTF-8 BOM is skipped, and
--- recoverable structure errors (stray or missing closing tags — common in
--- hand-edited addon metas) are tolerated instead of aborting the document.
---@param xml string
---@return table | nil rootNode
---@return string | nil parseError
function GameInfo.ParseMeta(xml)
    local root = scanMeta(xml)
    if not root then
        return nil, 'no root element'
    end

    return root
end

--[[ Format specs ]]

local libTable = nil
local specCache = {}

local function newSpecEnv()
    return {
        joaat = ujoaat,
        log = function(message)
            IO.Debug(('gameinfo: %s'):format(message))
        end,
        -- Label marking is a bake-time concern (breakout collects the
        -- wanted set for the text bake); the runtime just ignores it.
        wantLabel = function() end,

        -- Minimal stdlib surface, mirroring the gopher-lua state breakout
        -- opens for the same files (base + table + string + math).
        assert = assert,
        error = error,
        ipairs = ipairs,
        pairs = pairs,
        next = next,
        select = select,
        tonumber = tonumber,
        tostring = tostring,
        type = type,
        string = string,
        table = table,
        math = math
    }
end

local function loadChunk(filePath, env)
    local code = LoadResourceFile(CURRENT_RESOURCE, filePath)
    if not code then
        return nil
    end

    local chunk, chunkError = load(code, ('@%s'):format(filePath), 't', env)
    if not chunk then
        IO.Error(('gameinfo: failed to compile %s: %s'):format(filePath, chunkError))
        return nil
    end

    return chunk()
end

--- Loads (and caches) a format spec from shared/gameinfo/<GAMENAME>/<name>.lua.
--- Returns nil when the spec does not exist for the current game.
---@param name string
---@return table | nil
function GameInfo.LoadSpec(name)
    local cached = specCache[name]
    if cached ~= nil then
        return cached or nil
    end

    if not libTable then
        libTable = loadChunk('shared/gameinfo/lib.lua', newSpecEnv())
        if not libTable then
            IO.Warn('gameinfo: shared/gameinfo/lib.lua missing — format specs unavailable')
            specCache[name] = false
            return nil
        end
    end

    local env = newSpecEnv()
    env.lib = libTable

    local spec = loadChunk(('shared/gameinfo/%s/%s.lua'):format(GAMENAME, name), env)
    specCache[name] = spec or false

    return spec
end

local function sectionConsumesRoot(section, rootTag)
    local roots = section.roots
    for i = 1, #roots do
        if roots[i] == rootTag then
            return true
        end
    end
    return false
end

--- Whether any section of the spec consumes documents with this root element.
---@param spec table
---@param rootTag string | nil
---@return boolean
function GameInfo.SpecConsumesRoot(spec, rootTag)
    if not rootTag then
        return false
    end

    local sections = spec.sections
    for i = 1, #sections do
        if sectionConsumesRoot(sections[i], rootTag) then
            return true
        end
    end

    return false
end

--- Runs one parsed document through the spec's sections, invoking
--- onRecord(sectionName, key, record) for every extracted record.
--- No aggregation happens here (unlike the bake): consumers decide how to
--- register/override records.
---@param spec table
---@param rootNode table
---@param ctx table passed through to extractors ({ fileType, pack, path })
---@param onRecord fun(sectionName: string, key: string, record: table)
function GameInfo.RunSpec(spec, rootNode, ctx, onRecord)
    local rootTag = rootNode.tag
    local sections = spec.sections

    for i = 1, #sections do
        local section = sections[i]

        if sectionConsumesRoot(section, rootTag) then
            local nodes = section.select(rootNode)

            for j = 1, #nodes do
                local key, record = section.extract(nodes[j], ctx)

                if key ~= nil and record ~= nil then
                    onRecord(section.name, key, record)
                end
            end
        end
    end
end
