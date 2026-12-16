local function values()
    return 1, nil, 3, nil
end

local function pack(...)
    return { n = select("#", ...), ... }
end

local expanded = pack(values())
local collapsed = pack((values()))

return expanded.n, expanded[1], expanded[2], expanded[3], expanded[4],
    collapsed.n, collapsed[1]
