---
name: context-compressor
description: Automatic context compression, rolling session digest builder, and transcript compaction helper. Keeps long coding sessions lean via .agents/codemap/session_digest.md, caveman_compress.py, and PreInvocation hook monitoring.
---

# Context Compression & Rolling Session Digest

Keep active context tight and lossless when working on large multi-step tasks.

## Automatic Mechanisms
1. **`SessionStart` Hook (`.agents/hooks.json`)**:
   - Auto-rebuilds `.agents/codemap/` if source files changed (`--if-stale`).
   - Injects a ~100-token startup pointer to `CODEMAP.md` and Caveman token hygiene.
2. **`PreInvocation` Hook (`.agents/hooks.json`)**:
   - Watches `transcriptPath` size and step count.
   - Once transcript exceeds 45 steps or 45 KB (and every +25 steps after), generates `.agents/codemap/session_digest.md` and suggests reading the digest or running `/compact`.

## Manual Usage
- Generate/update rolling digest: `python scripts/context_compressor.py --digest`
- Compress a transcript JSONL into a dense summary: `python scripts/context_compressor.py --transcript <path/to/transcript.jsonl>`
- Run self-test: `python scripts/context_compressor.py --selftest`
- When context fills up in chat, recommend `/compact` to the user after saving state to `.agents/codemap/session_digest.md`.
