--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[
	Title : Files
	Description : File path helpers - glob matching (CFX manifest style) and
	deduplicated directory trees used to replicate resolved file paths to clients.

	Glob syntax: `*` and `?` within a path segment, `**` as a full segment for
	recursive matching. `[` / `]` are treated as literal characters since SEED
	uses `[folder]` as a grouping naming convention.

	Tree format: hash part = subdirectory name -> subtree, array part = file
	names in that directory. Each directory name is stored/sent exactly once.
]]

Files = {}

---@param path string
---@return boolean
function Files.HasGlob(path)
    return path:find("[*?]") ~= nil
end

--- Forward slashes, no duplicate slashes, no leading `./` or `/`.
---@param path string
---@return string
function Files.Normalize(path)
    path = path:gsub("\\", "/")
    path = path:gsub("/+", "/")
    path = path:gsub("^%./", "")
    path = path:gsub("^/", "")
    return path
end

---@param path string
---@return string[]
function Files.Split(path)
    local parts = {}
    for part in path:gmatch("[^/]+") do
        parts[#parts + 1] = part
    end
    return parts
end

--- Matches a single path segment against a pattern segment that may contain
--- `*` and `?`. Backtracking matcher, brackets are literal.
---@param pattern string
---@param name string
---@return boolean
function Files.SegmentMatch(pattern, name)
    if pattern == "*" then
        return true
    end

    local patternLen, nameLen = #pattern, #name
    local pi, ni = 1, 1
    local starPi, starNi = 0, 0

    while ni <= nameLen do
        local c = pi <= patternLen and pattern:sub(pi, pi) or nil

        if c == "*" then
            starPi, starNi = pi, ni
            pi = pi + 1
        elseif c == "?" or c == name:sub(ni, ni) then
            pi = pi + 1
            ni = ni + 1
        elseif starPi > 0 then
            -- Mismatch: fall back to the last `*`, advancing the name.
            pi = starPi + 1
            starNi = starNi + 1
            ni = starNi
        else
            return false
        end
    end

    while pi <= patternLen and pattern:sub(pi, pi) == "*" do
        pi = pi + 1
    end

    return pi > patternLen
end

--- Matches split path segments against split pattern segments, `**` matching
--- any number of segments (including zero, including the file name).
---@param patternParts string[]
---@param pathParts string[]
---@param pi? integer
---@param si? integer
---@return boolean
function Files.MatchSegments(patternParts, pathParts, pi, si)
    pi = pi or 1
    si = si or 1

    while pi <= #patternParts do
        local seg = patternParts[pi]

        if seg == "**" then
            if pi == #patternParts then
                return true
            end

            for j = si, #pathParts + 1 do
                if Files.MatchSegments(patternParts, pathParts, pi + 1, j) then
                    return true
                end
            end

            return false
        end

        if si > #pathParts or not Files.SegmentMatch(seg, pathParts[si]) then
            return false
        end

        pi = pi + 1
        si = si + 1
    end

    return si == #pathParts + 1
end

---@param pattern string
---@param path string
---@return boolean
function Files.PathMatch(pattern, path)
    return Files.MatchSegments(Files.Split(pattern), Files.Split(path))
end

--- Inserts a file path into a directory tree.
---@param tree table
---@param filePath string
---@return boolean added false if the file was already present
function Files.TreeInsert(tree, filePath)
    local parts = Files.Split(filePath)
    if #parts == 0 then
        return false
    end

    local node = tree
    for i = 1, #parts - 1 do
        local dir = parts[i]
        local child = node[dir]
        if type(child) ~= "table" then
            child = {}
            node[dir] = child
        end
        node = child
    end

    local fileName = parts[#parts]
    for i = 1, #node do
        if node[i] == fileName then
            return false
        end
    end

    node[#node + 1] = fileName
    return true
end

--- Merges a (delta) tree into an existing tree.
---@param dst table
---@param src table
function Files.TreeMerge(dst, src)
    for i = 1, #src do
        local fileName = src[i]
        local found = false

        for j = 1, #dst do
            if dst[j] == fileName then
                found = true
                break
            end
        end

        if not found then
            dst[#dst + 1] = fileName
        end
    end

    for key, child in pairs(src) do
        if type(key) == "string" then
            local dstChild = dst[key]
            if type(dstChild) ~= "table" then
                dstChild = {}
                dst[key] = dstChild
            end

            Files.TreeMerge(dstChild, child)
        end
    end
end

--- Resolves a glob pattern against a directory tree.
---@param tree table
---@param pattern string
---@return string[] sorted matching file paths
function Files.TreeMatch(tree, pattern)
    local patternParts = Files.Split(Files.Normalize(pattern))
    local results = {}
    local seen = {}
    local prefix = {}

    local function addResult(fileName)
        local path
        if #prefix > 0 then
            path = table.concat(prefix, "/") .. "/" .. fileName
        else
            path = fileName
        end

        if not seen[path] then
            seen[path] = true
            results[#results + 1] = path
        end
    end

    local function collectAll(node)
        for i = 1, #node do
            addResult(node[i])
        end

        for key, child in pairs(node) do
            if type(key) == "string" then
                prefix[#prefix + 1] = key
                collectAll(child)
                prefix[#prefix] = nil
            end
        end
    end

    local function walk(node, pi)
        local seg = patternParts[pi]
        if seg == nil then
            return
        end

        local isLast = pi == #patternParts

        if seg == "**" then
            if isLast then
                collectAll(node)
                return
            end

            -- `**` consumes zero segments here...
            walk(node, pi + 1)

            -- ...or one or more directories.
            for key, child in pairs(node) do
                if type(key) == "string" then
                    prefix[#prefix + 1] = key
                    walk(child, pi)
                    prefix[#prefix] = nil
                end
            end

            return
        end

        if isLast then
            for i = 1, #node do
                if Files.SegmentMatch(seg, node[i]) then
                    addResult(node[i])
                end
            end

            return
        end

        for key, child in pairs(node) do
            if type(key) == "string" and Files.SegmentMatch(seg, key) then
                prefix[#prefix + 1] = key
                walk(child, pi + 1)
                prefix[#prefix] = nil
            end
        end
    end

    walk(tree, 1)
    table.sort(results)

    return results
end
