return function(Rima)
    local env = { direct = false }
    local backing = { removed = 7 }
    local reads, writes = 0, 0

    setmetatable(env, {
        __index = function(object, key)
            assert(rawequal(object, env), "__index must receive the original environment")
            reads = reads + 1
            return backing[key]
        end,
        __newindex = function(object, key, value)
            assert(rawequal(object, env), "__newindex must receive the original environment")
            writes = writes + 1
            backing[key] = value
        end,
    })

    local direct = Rima.run([[
local original = direct
direct = 9
virtual = false
removed = nil
return original
]], "@environment-writes", env)
    assert(direct == false, "an existing false field must bypass __index")
    assert(rawget(env, "direct") == 9, "an existing environment field must be updated directly")
    assert(writes == 2, "only missing environment fields must invoke __newindex")
    assert(rawget(env, "virtual") == nil, "virtual writes must not create raw environment fields")

    local virtual, removed = Rima.run(
        "return virtual, removed",
        "@environment-reuse",
        env
    )
    assert(virtual == false, "later execution must preserve a virtual false value")
    assert(removed == nil, "later execution must see a removed backing field")
    assert(reads == 2, "only missing environment fields must invoke __index")

    local store = { count = 4 }
    local forwarded = setmetatable({}, { __index = store, __newindex = store })
    local count = Rima.run("count = count + 1; return count", "@environment-table", forwarded)
    assert(count == 5 and store.count == 5, "table metamethods must forward global reads and writes")
    assert(rawget(forwarded, "count") == nil, "table forwarding must not create a raw environment field")
end
