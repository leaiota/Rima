local value = 10
local saved, reused

do
    local value = value + 1
    saved = function()
        return value
    end
end

do
    local value = value + 2
    reused = value
end

local function factorial(number)
    if number == 0 then
        return 1
    end
    return number * factorial(number - 1)
end

local attempts = 0
repeat
    attempts = attempts + 1
    local finished = attempts == 3
    if attempts >= 5 then
        break
    end
until finished
assert(attempts == 3, "until must see locals declared in the repeat body")

local numeric = {}
for index = 1, 3 do
    numeric[index] = function()
        return index
    end
end

return value, saved(), reused, factorial(4), attempts,
    numeric[1](), numeric[2](), numeric[3]()
