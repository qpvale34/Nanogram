# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 8 source files | 1787 lines | ~14,775 raw tokens | 60 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (133L): `CellState`(L3-L3) `NonogramPuzzle`(L5-L82) -> `size`:L26-26, `totalTargetCells`:L44-52, `_computeLineClues`:L54-68, `isLineSatisfied`:L70-81

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (116L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L116) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-115
- **`lib/screens/puzzle_screen.dart`** (446L): `PuzzleScreen`(L5-L21) `_PuzzleScreenState`(L23-L446) -> `createState`:L20-20, `initState`:L31-34, `_resetGrid`:L36-42, `_selectPuzzle`:L44-49, `_toggleCell`:L51-65, `_autoSolve`:L67-78, `_checkSolved`:L80-98, `_showSolvedDialog`:L100-145, +1 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (685L): `GlbMaterial`(L8-L18) `GlbTriangle`(L20-L32) `GlbMeshData`(L34-L48) `GlbLoader`(L50-L344) -> `vertexCount`:L45-45, `triangleCount`:L46-46, `materialCount`:L47-47, `fromAsset`:L51-56, `processMesh`:L144-209, `_linearToSrgb`:L289-292, `_readVec3Accessor`:L294-316, `_readScalarIntAccessor`:L318-343, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (32L): -> `main`:L5-32
