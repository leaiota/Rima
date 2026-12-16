return function(Rima)
    local env = { direct = false }
    local backing = { direct = "fallback", inherited = 7, falseValue = false }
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

    local direct, inherited, falseValue, missing = Rima.run(
        "return direct, inherited, falseValue, missing",
        "@environment-reads",
        env
    )
    assert(direct == false, "an existing false field must bypass __index")
    assert(inherited == 7, "a missing global must read through __index")
    assert(falseValue == false, "__index must preserve false")
    assert(missing == nil, "__index must preserve nil")
    assert(reads == 3, "only missing environment fields must invoke __index")

    Rima.run(
        "direct = 9; virtual = 12; virtualFalse = false; inherited = nil",
        "@environment-writes",
        env
    )
    assert(rawget(env, "direct") == 9, "an existing environment field must be updated directly")
    assert(backing.direct == "fallback", "a direct write must not reach __newindex")
    assert(writes == 3, "only missing environment fields must invoke __newindex")
    assert(backing.virtual == 12, "__newindex must receive the assigned value")
    assert(backing.virtualFalse == false, "__newindex must preserve false")
    assert(backing.inherited == nil, "assigning nil must remove the backing field")
    assert(
        rawget(env, "virtual") == nil and rawget(env, "virtualFalse") == nil and rawget(env, "inherited") == nil,
        "virtual writes must not create raw environment fields"
    )

    local virtual, virtualFalse, removed = Rima.run(
        "return virtual, virtualFalse, inherited",
        "@environment-reuse",
        env
    )
    assert(virtual == 12, "later execution with the same environment must see virtual writes")
    assert(virtualFalse == false, "later execution must preserve a virtual false value")
    assert(removed == nil, "later execution must see a removed backing field")

    local store = { count = 4 }
    local forwarded = setmetatable({}, { __index = store, __newindex = store })
    local count = Rima.run("count = count + 1; return count", "@environment-table", forwarded)
    assert(count == 5 and store.count == 5, "table metamethods must forward global reads and writes")
    assert(rawget(forwarded, "count") == nil, "table forwarding must not create a raw environment field")
end
