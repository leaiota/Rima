return function(Rima)
    local weak = setmetatable({}, { __mode = "v" })

    local function startCallback()
        local callback = Rima.run("return function() coroutine.yield() end", nil, { coroutine = coroutine })
        local thread = coroutine.create(callback)
        local argument = {}
        weak[1], weak[2] = argument, callback
        assert(coroutine.resume(thread, argument))
        return thread
    end

    local thread = startCallback()
    assert(coroutine.status(thread) == "suspended")

    collectgarbage("collect")
    assert(weak[1] == nil, "suspended callback retained an unused argument")
    assert(weak[2] ~= nil, "suspended callback was collected")

    assert(coroutine.resume(thread))
    assert(coroutine.status(thread) == "dead")

    collectgarbage("collect")
    assert(weak[2] == nil, "finished callback was retained")
end
