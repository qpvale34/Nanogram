# Reklam Getirisi Uygulamasi — Agent Directives

## Project Overview
- **App**: Reklam Getirisi Uygulamasi (Flutter 3.47.0 / Dart 3.13.0, SDK at `E:\flutter`)
- **Structure**: `lib/` (Flutter app), `test/` (unit/widget tests), `integration_test/` (integration tests)

## Model Delegation & Cost Policy
- Keep planning/architecture/review on the orchestrator; delegate simple coding, boilerplate, scaffolding, formatting, and routine test runs to the cheapest capable model (`antigravity/gemini-4-hydrogen` with `thought_level: "low"` or `claude-haiku-5-5` with `effort: "low"`).

## Token-Minimal Workflow
- Use `reklam-codemap` MCP / `.agents/codemap/CODEMAP.md` before reading Dart/Kotlin/XML files.
- Read bounded `StartLine`/`EndLine` slices; use `agy-fast`, `fastsh`, `rtk`, `dart` MCP, and `context7` MCP.
- Follow Caveman Lite (user-facing Turkish) / Full (agent handoffs) output hygiene.

## Verification Gate
- `E:\flutter\bin\flutter.bat analyze` (0 issues)
- `E:\flutter\bin\dart.bat format --output=none --set-exit-if-changed .`
- `E:\flutter\bin\flutter.bat test`
