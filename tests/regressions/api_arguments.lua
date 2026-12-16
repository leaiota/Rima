return function(Rima)
    local function reject(label, parameter, callback, ...)
        local ok, message = pcall(callback, ...)
        assert(not ok, label .. " must be rejected")
        assert(
            type(message) == "string" and message:find("'" .. parameter .. "'", 1, true),
            label .. " must report the invalid argument"
        )
    end

    local function checkChunkName(chunkName, expected)
        local ok, message = pcall(Rima.parse, "@", chunkName)
        assert(not ok and type(message) == "string", "parse must report a parse error")
        assert(
            message:find(expected .. ":1:1:", 1, true),
            "parse must preserve the diagnostic chunk name"
        )
        if chunkName == "" then
            assert(not message:find("@rima:1:1:", 1, true), "parse must preserve an empty chunk name")
        end
    end

    reject("parse nil source", "source", Rima.parse, nil)
    reject("run numeric source", "source", Rima.run, 7)
    reject("run false chunk name", "chunkName", Rima.run, "return 7", false)

    checkChunkName(nil, "@rima")
    checkChunkName("", "")

    local empty = Rima.parse("", "")
    assert(select("#", Rima.execute(empty)) == 0, "an empty AST must return zero values")
    assert(select("#", Rima.run("", "")) == 0, "empty source must return zero values")

    local source = "return 7"
    local ast = Rima.parse(source)
    reject("run false environment", "env", Rima.run, source, nil, false)
    reject("execute false environment", "env", Rima.execute, ast, false)
end
