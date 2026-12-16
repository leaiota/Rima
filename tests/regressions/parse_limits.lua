return function(Rima)
    local function reject(source, diagnostic)
        local ok, message = pcall(Rima.parse, source, "@parse-limits")
        assert(not ok, "expected rejection: " .. diagnostic)
        assert(
            type(message) == "string" and message:find(diagnostic, 1, true),
            "expected " .. diagnostic .. ", got " .. tostring(message)
        )
    end

    local function names(count)
        local variables = {}
        for index = 1, count do
            variables[index] = "v" .. index
        end
        return table.concat(variables, ",")
    end

    local function declarations(count)
        return "local " .. names(count) .. "\n"
    end

    do
        local source = "--[[" .. string.rep(" ", 8 * 1024 * 1024 - 6) .. "]]"
        assert(Rima.parse(source, "@source-at-limit"))
        reject("@" .. source, "source exceeds internal size limit")
    end

    local localLimit = "too many active local variables"
    assert(Rima.parse(declarations(200), "@locals-at-limit"))
    reject(declarations(201), localLimit)

    assert(Rima.parse(declarations(196) .. "for item = 1, 1 do end", "@numeric-for-at-limit"))
    reject(declarations(197) .. "for item = 1, 1 do end", localLimit)
    assert(Rima.parse(declarations(195) .. "for key, value in pairs({}) do end", "@generic-for-at-limit"))
    reject(declarations(196) .. "for key, value in pairs({}) do end", localLimit)

    assert(Rima.parse("do\n" .. declarations(200) .. "end\n" .. declarations(200), "@reused-slots"))
    assert(Rima.parse(
        declarations(200) .. "return function()\n" .. declarations(200) .. "end",
        "@independent-function-locals"
    ))

    local closure = "function() return " .. names(60) .. ",v1 end"
    assert(Rima.parse(declarations(60) .. "return " .. closure .. "," .. closure, "@independent-upvalues"))
    reject(declarations(61) .. "return function() return " .. names(61) .. " end", "too many upvalues")

    local function nestedExpression(depth)
        return "return " .. string.rep("(", depth) .. "true" .. string.rep(")", depth)
    end

    -- PUC Lua 5.1.5 accepts 196 parentheses around true after return, but rejects 197.
    assert(Rima.parse(nestedExpression(196), "@syntax-at-limit"))
    reject(nestedExpression(197), "syntax nesting limit exceeded")
end
