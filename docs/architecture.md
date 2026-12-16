# Source reading guide

简体中文: [architecture_zh.md](architecture_zh.md).

Read [rima.lua](../rima.lua) by searching for the symbols named below.
AST fields describe internal implementation, not a stable interface. Only reuse
ASTs within the same Rima version; hand-built, modified, or restored ASTs may fail.

## Follow the counter

This is the counter from the [README](../README.md), unchanged:

```lua
local Rima = require("rima")
local ast = Rima.parse([[
    local total = ...
    return function(amount)
        total = total + amount
        return total * multiplier
    end
]], "@counter")

local first = Rima.execute(ast, { multiplier = 2 }, 3)
local second = Rima.execute(ast, { multiplier = 4 }, 9)

assert(first(1) == 8)
assert(second(1) == 40)
assert(first(1) == 10)
```

## From source to resolved AST

Start at the public API: `run` combines `parse` and `execute`.
`parse` runs `tokenize` → `parseTokens` → `Resolver:run` → `annotateLua51Semantics`.

`Lexer:run` produces tokens with kinds, values, and source locations.
`Parser:run` builds a vararg `Chunk`. In this counter, its statements are a `Local`
declaration and a `Return` containing a `Function`. Expression nodes describe names, calls, and operators.

`Resolver:resolveName` classifies each name as local, upvalue, or global.
The chunk's `total` uses local slot 0; the returned function's `total` uses upvalue 0.
Its parameter `amount` uses local slot 0 in a different function frame, while
`multiplier` is global. Slots and runtime upvalues start at 0; descriptor arrays
start at 1. `Resolver:addUpvalue` records the source in the immediate parent,
and `Resolver:resolveFunction` attaches those descriptors to the function node.

## From execution to a live closure

`execute` uses `newFunction` to create a host Lua wrapper. Each invocation creates
a frame; `declare` creates cells for its locals. In this counter, the first
execution creates the cell `{ value = 3 }` for `total`.

The `Function` branch in `evalNode` captures that cell, rather than copying 3.
`newFunction` keeps the captured cells and the original `env` reference.
`leaveBlock` removes the outer frame's slot references on return; the returned
closure still holds the cell. Later calls use `assign` to update its `value`.

Thus `first(1)` changes its total from 3 to 4 and reads `multiplier` from its
environment, producing 8. `second` has a separate cell starting at 9 and produces
40. Calling `first` again changes its own total to 5 and produces 10.
Reusing the AST shares structure, not local state; the environment remains a live reference.

## Why the semantic annotation pass exists

After binding, `annotateLua51Semantics` records Lua 5.1 numeric and deferred-local
behavior. `numericValue` supplies annotated numeric results; `preserveLocalCell`
lets a short-circuit expression retain a local cell until its value is needed.
`evalOperand` returns `(value, cell)`; when a cell is present, `readOperand` reads its current value at the point of use.
These annotations preserve observable behavior, rather than merely making execution faster.
The counter has no constant arithmetic or short-circuit expressions, so it does
not exercise these cases. Follow the fields below when exploring other expressions.

## Minimal field map

This is a reading aid for internal fields, not an AST compatibility contract.

| Field | Written by | Read by |
| --- | --- | --- |
| `binding` | `Resolver:declareLocal`, `Resolver:resolveName` | `declare`, `evalNode`, `assign` |
| `resolution.upvalues` | `Resolver:addUpvalue`, `Resolver:resolveFunction` | `evalNode` (`Function`) |
| `firstSlot`, `limitSlot` | `Resolver:leaveScope` | `leaveBlock`, as `[firstSlot, limitSlot)` |
| `numericValue`, `preserveLocalCell` | `annotateLua51Semantics` | `evalOperand`, `evalNode` |
| Counter cells' `value` | Created by `declare`, updated by `assign` | `evalNode`, `readOperand` |

## Three expression shapes

Read `BINARY_PRIORITY`, `UNARY_PRIORITY`, and `Parser:parseSubexpression` together.
The parser accepts an operator only when `leftPriority > limit`, then parses its
right operand with `rightPriority` as the new limit.

- `a - b - c` becomes `(a - b) - c`: equal priorities leave the second `-` to the outer call.
- `a ^ b ^ c` becomes `a ^ (b ^ c)`: the lower right priority admits the next `^`.
- `-2 ^ 2` becomes `-(2 ^ 2)`: exponentiation binds more tightly than unary minus.

## Continue with regressions

- [AST reuse](../tests/regressions/ast_reuse.lua): separate closure state and live environments.
- [Assignment order](../tests/regressions/assignment_order.lua): local cells and the timing of reads and writes.
- [Active function lifetime](../tests/regressions/active_function_lifetime.lua): retained references across coroutine suspension.
