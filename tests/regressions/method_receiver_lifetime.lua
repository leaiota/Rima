return function(Rima)
    local weak = setmetatable({}, { __mode = "v" })

    local function makeReceiver(method)
        local receiver = { pause = method }
        weak[1] = receiver
        return receiver
    end

    local caller = Rima.run([[
return function()
    local function pause(self)
        self = nil
        coroutine.yield()
    end

    makeReceiver(pause):pause()
end
]], nil, { coroutine = coroutine, makeReceiver = makeReceiver })

    local thread = coroutine.create(caller)
    assert(coroutine.resume(thread))
    assert(coroutine.status(thread) == "suspended")

    collectgarbage("collect")
    assert(weak[1] == nil, "suspended method call retained its temporary receiver")

    assert(coroutine.resume(thread))
    assert(coroutine.status(thread) == "dead")
end
