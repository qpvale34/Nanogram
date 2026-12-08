---
name: caveman-mode
description: Ultra-dense technical communication and input compression ("Caveman" protocol) that cuts 45-75% of output and memory tokens while keeping 100% of file paths, symbol names, line numbers, URLs, and code untouched. Use automatically on every response and when compressing docs/handoffs.
---

# Caveman Token-Saving Protocol

Always maximize information density per token without sacrificing technical accuracy or correctness.

## Compression Levels
- **lite** (default for Turkish user-facing explanations): Natural concise sentences, zero pleasantries, zero throat-clearing ("Harika soru!", "Şimdi adım adım bakalım..."), zero redundant recaps.
- **full** (recommended for agent handoffs, tool summaries, logs, internal docs): Drop articles/filler transitions, prefer bullet triplets (`Dosya -> Değişiklik -> Doğrulama`), keep exact technical nouns and numbers.
- **ultra** (for dense memory digests & scratchpads): Telegraphic `SYM|LOC|CHANGE|TEST` notation, abbreviations only when unambiguous.

## Non-Negotiable Invariants
1. **NEVER** abbreviate or paraphrase file paths, `[basename](file:///...)` links, Dart/Kotlin symbol names, CLI commands, line numbers (`#L12-L40`), or test failure output.
2. **NEVER** drop safety/correctness checks or omit real errors to save tokens.
3. Prefer reading/editing exact slices via `.agents/codemap/CODEMAP.md` or `reklam-codemap` MCP before opening files.

## Automated Compression Tool
Run `python scripts/caveman_compress.py` (or MCP tool `compress_text`) to compress verbose markdown docs, handoffs, or memory notes:
- Self-test: `python scripts/caveman_compress.py --selftest`
- Compress a file to stdout: `python scripts/caveman_compress.py --input docs/PERFORMANCE_BUDGET.md --mode full`
- Update a file in-place: `python scripts/caveman_compress.py --input notes.md --in-place --mode full`
