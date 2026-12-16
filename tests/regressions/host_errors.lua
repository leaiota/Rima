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

    local callback = Rima.run(
        "return function() hostFail() end", "@host-errors", { hostFail = hostFail }
    )
    checkError("returned script callback", failure, callback)
end
