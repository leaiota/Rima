return function(Rima)
    local function reject(label, parameter, expectedType, callback, ...)
        local ok, message = pcall(callback, ...)
        assert(not ok, label .. " must be rejected")
        assert(
            type(message) == "string"
                and message:find("'" .. parameter .. "'", 1, true)
                and message:find(expectedType .. " expected", 1, true),
            label .. " must report the invalid argument"
        )
    end

    local function checkChunkName(apiName, chunkName, expected)
        local ok, message = pcall(Rima[apiName], "@", chunkName)
        assert(not ok and type(message) == "string", apiName .. " must report a parse error")
        assert(
            message:find(expected .. ":1:1:", 1, true),
            apiName .. " must preserve the diagnostic chunk name"
        )
        if chunkName == "" then
            assert(not message:find("@rima:1:1:", 1, true), apiName .. " must preserve an empty chunk name")
        end
    end

    for _, apiName in ipairs({ "parse", "run" }) do
        local api = Rima[apiName]
        reject(apiName .. " nil source", "source", "string", api, nil)
        for _, source in ipairs({ false, 7 }) do
            reject(apiName .. " " .. type(source) .. " source", "source", "string", api, source)
        end

        checkChunkName(apiName, nil, "@rima")
        checkChunkName(apiName, "@api-arguments", "@api-arguments")
        checkChunkName(apiName, "", "")

        for _, chunkName in ipairs({ false, 7, {} }) do
            reject(
                apiName .. " " .. type(chunkName) .. " chunk name", "chunkName", "string", api,
                "return 7", chunkName
            )
        end
    end

    local empty = Rima.parse("", "")
    assert(select("#", Rima.execute(empty)) == 0, "an empty AST must return zero values")
    assert(select("#", Rima.run("", "")) == 0, "empty source must return zero values")

    local source = "return 7"
    local ast = Rima.parse(source)
    assert(Rima.run(source, nil, nil) == 7, "run must accept a nil environment")
    assert(Rima.run(source, nil, {}) == 7, "run must accept a table environment")
    assert(Rima.execute(ast, nil) == 7, "execute must accept a nil environment")
    assert(Rima.execute(ast, {}) == 7, "execute must accept a table environment")

    for _, env in ipairs({ false, 7, "invalid" }) do
        reject("run " .. type(env) .. " environment", "env", "table", Rima.run, source, nil, env)
        reject("execute " .. type(env) .. " environment", "env", "table", Rima.execute, ast, env)
    end
end
