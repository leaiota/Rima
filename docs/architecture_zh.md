# 源码阅读指南

English: [architecture.md](architecture.md).

阅读 [rima.lua](../rima.lua) 时，搜索下文提到的符号名即可定位。
AST 字段属于内部实现，不是稳定接口。AST 只供同一 Rima 版本内复用；
不保证手工构造、修改或持久化恢复的 AST 能正确执行。

## 沿着 counter 阅读

下面原样使用 [README](../README_zh.md) 中的 counter：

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

## 从源码到已绑定的 AST

从公开 API 开始：`run` 组合了 `parse` 和 `execute`。
`parse` 依次执行 `tokenize` → `parseTokens` → `Resolver:run` → `annotateLua51Semantics`。

`Lexer:run` 产生包含种类、值和源码位置的 token。
`Parser:run` 构造支持可变参数的 `Chunk`。在这个 counter 中，语句依次为
`Local` 声明和包含 `Function` 的 `Return`。表达式节点则描述名称、调用和运算符。

`Resolver:resolveName` 将名称分为 local、upvalue 或 global。
chunk 中的 `total` 使用 local slot 0；返回函数里的 `total` 使用 upvalue 0。
参数 `amount` 在另一个函数帧中使用 local slot 0，而 `multiplier` 是 global。
slot 和运行时 upvalue 从 0 编号，描述符数组从 1 编号。
`Resolver:addUpvalue` 记录直接父函数中的捕获来源，
`Resolver:resolveFunction` 将这些描述符附到函数节点上。

## 从执行到存活的闭包

`execute` 通过 `newFunction` 创建宿主 Lua 包装函数。每次调用都会创建
frame，`declare` 为局部变量创建 cell。在这个 counter 中，第一次执行
创建 `total` 的 cell `{ value = 3 }`。

`evalNode` 的 `Function` 分支捕获这个 cell，而不是复制数值 3。
`newFunction` 保留捕获的 cell 和原 `env` 引用。
外层返回时，`leaveBlock` 清除其 frame 中的槽位引用；返回的闭包仍持有
这个 cell。之后调用闭包时，`assign` 更新其中的 `value`。

因此，`first(1)` 把自己的 total 从 3 改为 4，再从环境中读取 `multiplier`，
得到 8。`second` 有另一个从 9 开始的 cell，得到 40。
再次调用 `first` 时，它自己的 total 变为 5，得到 10。
复用 AST 共享的是结构，而非局部状态；环境始终是实时引用。

## 为什么需要语义注解

绑定完成后，`annotateLua51Semantics` 记录 Lua 5.1 的数值和延迟读取 local 的行为。
`numericValue` 提供注解后的数值结果；`preserveLocalCell` 允许短路表达式
保留 local cell，直到需要它的值。`evalOperand` 返回 `(value, cell)`；
若存在 cell，`readOperand` 在使用时读取其中的当前值。
这些注解用于保留可观察行为，而不只是加快执行。
counter 没有常量算术或短路表达式，因此不会触发这些情况；
探索其他表达式时，可沿着下表查找字段的生产与消费位置。

## 最小字段表

此表只帮助阅读内部字段，不承诺 AST 兼容性。

| 字段 | 写入方 | 读取方 |
| --- | --- | --- |
| `binding` | `Resolver:declareLocal`、`Resolver:resolveName` | `declare`、`evalNode`、`assign` |
| `resolution.upvalues` | `Resolver:addUpvalue`、`Resolver:resolveFunction` | `evalNode` 的 `Function` 分支 |
| `firstSlot`、`limitSlot` | `Resolver:leaveScope` | `leaveBlock`，区间为 `[firstSlot, limitSlot)` |
| `numericValue`、`preserveLocalCell` | `annotateLua51Semantics` | `evalOperand`、`evalNode` |
| counter cell 的 `value` | `declare` 创建，`assign` 更新 | `evalNode`、`readOperand` |

## 三种表达式形状

一起阅读 `BINARY_PRIORITY`、`UNARY_PRIORITY` 和 `Parser:parseSubexpression`。
Parser 仅在 `leftPriority > limit` 时接纳运算符，随后以 `rightPriority`
作为新门槛解析右操作数。

- `a - b - c` 解析为 `(a - b) - c`：左右优先级相等，第二个 `-` 留给外层调用。
- `a ^ b ^ c` 解析为 `a ^ (b ^ c)`：较低的右优先级允许下一个 `^` 进入右子树。
- `-2 ^ 2` 解析为 `-(2 ^ 2)`：幂运算比一元负号结合得更紧。

## 继续阅读回归用例

- [AST 复用](../tests/regressions/ast_reuse.lua)：独立的闭包状态与实时环境引用。
- [赋值顺序](../tests/regressions/assignment_order.lua)：local cell，以及读写发生的时机。
- [活动函数生命周期](../tests/regressions/active_function_lifetime.lua)：coroutine 暂停期间保留的引用。
