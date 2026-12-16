return function(Rima)
    local function checkError(label, expected, callback, ...)
        local ok, actual = pcall(callback, ...)
        assert(not ok, label .. " must fail")
        assert(rawequal(actual, expected), label .. " changed the error value")
    end

    local failure = { message = "host operation failed" }
    local function hostFail()
        error(failure, 0)
    end

    checkError(
        "run host call", failure, Rima.run,
        "return hostFail() + 1", "@host-errors", { hostFail = hostFail }
    )

    local ast = Rima.parse("return hostFail()", "@host-errors")
    checkError("execute false error", false, Rima.execute, ast, {
        hostFail = function()
            error(false, 0)
        end,
    })
    checkError("execute nil error", nil, Rima.execute, ast, {
        hostFail = function()
            error(nil, 0)
        end,
    })

    local callback = Rima.run(
        "return function() hostFail() end", "@host-errors", { hostFail = hostFail }
    )
    local function invokeCallback(callback)
        return callback()
    end
    checkError("returned script callback", failure, invokeCallback, callback)

    checkError(
        "environment read", failure, Rima.run,
        "return missing", "@host-errors", setmetatable({}, { __index = hostFail })
    )
    checkError(
        "environment write", failure, Rima.run,
        "missing = 1", "@host-errors", setmetatable({}, { __newindex = hostFail })
    )
end
