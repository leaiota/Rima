local calls = 0
local function mark()
    calls = calls + 1
    return "evaluated"
end

local skippedAnd = false and mark()
local skippedOr = true or mark()
local zero = 0
local empty = ""
local zeroOr = zero or mark()
local emptyOr = empty or mark()
assert(calls == 0, "short-circuited operands must not run")

local needed = false or mark()
assert(calls == 1, "the required operand must run once")

local left, right = {}, {}
assert((left or right) == left, "or must return the original operand")
assert((left and right) == right, "and must return the original operand")

local value = 1
local function update()
    value = 2
    return 10
end

local deferred = (true and value) + update()
value = 1
local branched = (true and value or false) + update()

return skippedAnd, skippedOr, zeroOr, emptyOr, needed, calls, deferred, branched
