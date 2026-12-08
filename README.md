# Nanogram 3D

**Nanogram 3D** is a Flutter 5x5 Nonogram puzzle prototype featuring a pure-Dart 3D `.glb` trophy viewer and an automated Sculta 3D asset pipeline (`qpvale34/Nanogram`).

## Features

- **5x5 Nonogram Puzzles**: 3 built-in puzzles (*Yakut Kalp*, *Altın Taç*, *Zümrüt Kristal*) with row/column clue validation, Fill / X-mark toggle, Reset, and Auto-Solve.
- **3D Trophy Showcase (`Glb3DViewer`)**: Interactive pure-Dart GLB 2.0 binary parser & painter with Blinn-Phong shading, 360-degree touch-drag orbit, pinch-to-zoom, auto-rotate, wireframe overlay, and Studio PNG / 3D GLB toggle.
- **Sculta 3D Asset Pipeline**: 3 watertight `.glb` models and `.png` renders in `assets/models/` generated from `tools/sculta_models/`.

## GitHub APK Build

Double-click `GITHUB_CALISTIR.bat` (or run `github_setup_and_build.ps1`) to authenticate with GitHub CLI, push to `qpvale34/Nanogram`, and trigger the `build-android-apk.yml` GitHub Actions workflow.
