---
name: codebase-navigator
description: Mandatory zero-waste codebase lookup workflow using the Hybrid Structural Codemap (.agents/codemap/CODEMAP.md), SQLite FTS5/BM25 symbol index (symbols.db), and reklam-codemap MCP server instead of brute-force full-file reads or pure vector RAG.
---

# Hybrid Structural Codebase Navigator

Use **structural lookup -> exact line-range read** on every coding or investigation task.

## Workflow
1. **Locate symbols first** (choose the fastest available path):
   - MCP tools (`reklam-codemap`):
     - `search_symbols(query="MyHomePage", limit=10)` -> BM25-ranked `file_path#Lstart-Lend`
     - `get_file_outline(file_path="lib/main.dart")` -> class/method outline + exact line spans
     - `get_symbol_snippet(name="_incrementCounter")` -> bounded symbol code slice
     - `get_architecture_links(category="method_channel")` -> cross-layer Dart <-> Kotlin <-> XML bindings
   - CLI fallback: `python scripts/codemap_indexer.py --query <term>` or read sections of `.agents/codemap/CODEMAP.md`.
2. **Read ONLY needed line windows**:
   - Call `read_file` with explicit `StartLine` and `EndLine` matching the symbol range returned above.
   - Avoid whole-file reads for files > 200 lines unless explicitly required.
3. **Keep the map fresh**:
   - `.agents/hooks.json` runs `scripts/agent_hooks.py session-start` to rebuild `.agents/codemap/` automatically whenever source files changed (`--if-stale`).
   - Manual refresh after major refactors: `python scripts/codemap_indexer.py --build`.

## Why Hybrid Codemap + FTS5 Beats Pure Vector RAG Here
- **Exact line ranges (`#Lstart-Lend`)**: Vector chunking breaks mid-function; AST/Regex symbol extraction tracks exact declaration boundaries.
- **Cross-layer graph**: Directly indexes `MethodChannel`, `SharedPreferences` keys, SQLite tables, `reklam_getirisi_uygulamasi://` deep links, and Android `res/layout` `@+id/...` nodes.
- **Zero API cost & offline determinism**: Local SQLite FTS5 BM25 runs in < 5ms with zero embedding latency or rate limits.
