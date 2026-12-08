# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 8 source files | 1814 lines | ~14,997 raw tokens | 60 symbols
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
- **`lib/viewer/glb_3d_viewer.dart`** (712L): `GlbMaterial`(L9-L19) `GlbTriangle`(L21-L33) `GlbMeshData`(L35-L49) `GlbLoader`(L51-L345) -> `vertexCount`:L46-46, `triangleCount`:L47-47, `materialCount`:L48-48, `fromAsset`:L52-57, `processMesh`:L145-210, `_linearToSrgb`:L290-293, `_readVec3Accessor`:L295-317, `_readScalarIntAccessor`:L319-344, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (32L): -> `main`:L5-32
