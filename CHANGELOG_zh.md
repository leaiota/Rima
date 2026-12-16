# 更新日志

English: [CHANGELOG.md](CHANGELOG.md).

## v1.0.1 - 2026-12-16

- 梳理解释器的命名、注释和排版，保持公开 API 与执行行为不变。
- 将测试收敛到主要语言行为、宿主互操作和协程生命周期的代表性场景。
- 增加 GitHub Actions，检查 Lua 和 luac 5.1.5 版本、运行时语法及测试集。

## v1.0.0 - 2026-11-11

- 面向 PUC Lua 5.1.5 宿主的单文件 AST 解释器，支持源码解析、AST 复用和脚本执行。
- [README](README_zh.md) 列出了宿主 API 依赖、脚本环境用法和兼容性边界。
