# GEMINI.md — Reklam Getirisi Uygulamasi

- Always read and follow `AGENTS.md`.
- Query `reklam-codemap` MCP or `.agents/codemap/CODEMAP.md` before reading Dart/Kotlin/XML files; read bounded slices (`<= 150` lines).
- Follow Caveman output hygiene (Lite for Turkish user replies, Full for agent handoffs) and `.agents/hooks.json` context-hygiene hooks.
- Keep planning, architecture, and review on the orchestrator; delegate routine coding, boilerplate, formatting, and test runs to the cheapest capable model (`antigravity/gemini-4-hydrogen` with `thought_level: "low"` or `claude-haiku-5-5` with `effort: "low"`).
- Prefer `agy-fast`, `fastsh`, `rtk`, `dart` MCP, and `context7` MCP.
