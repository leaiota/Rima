# Changelog

简体中文: [CHANGELOG_zh.md](CHANGELOG_zh.md).

## v1.0.1 - 2026-12-16

- Clarify interpreter names, comments, and formatting while preserving the public API and execution behavior.
- Focus tests on representative language behavior, host interoperability, and coroutine lifetimes.
- Add GitHub Actions checks for Lua and luac 5.1.5, runtime syntax, and the test suite.

## v1.0.0 - 2026-11-11

- A single-file AST interpreter for PUC Lua 5.1.5 hosts, with support for parsing source code, reusing ASTs, and running scripts.
- The [README](README.md) documents host API dependencies, script environments, and compatibility limits.
