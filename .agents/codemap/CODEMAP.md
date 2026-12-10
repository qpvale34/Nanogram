# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 12 source files | 4014 lines | ~31,756 raw tokens | 136 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (485L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (78L): `HomeShell`(L6-L11) `_HomeShellState`(L13-L78) -> `createState`:L10-10, `_onPuzzleSolved`:L16-20, `build`:L23-77
- **`lib/screens/puzzle_screen.dart`** (533L): `PuzzleScreen`(L11-L36) `_PuzzleScreenState`(L38-L533) -> `_puzzles`:L25-30, `createState`:L35-35, `initState`:L65-81, `didUpdateWidget`:L84-89, `_initPuzzleState`:L91-114, `dispose`:L117-121, `_remainingOreCounts`:L123-131, `_selectPuzzle`:L133-139, +9 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (451L): `_BenchAction`(L7-L7) `ElectronicsWorkbench`(L9-L35) `_ElectronicsWorkbenchState`(L37-L224) `_MoldedOreTray`(L226-L329) -> `createState`:L34-34, `_showExample`:L39-69, `build`:L72-223, `build`:L244-328, `paint`:L335-411, `shouldRepaint`:L414-414, `build`:L424-450

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (746L): `GlbMaterial`(L9-L69) `GlbTriangle`(L71-L83) `GlbMeshData`(L85-L103) `GlbLoader`(L105-L403) -> `trophyPaintOrder`:L24-30, `vertexCount`:L100-100, `triangleCount`:L101-101, `materialCount`:L102-102, `fromAsset`:L106-111, `processMesh`:L200-265, `_linearToSrgb`:L348-351, `_readVec3Accessor`:L353-375, +11 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1227L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `TrophyGrid`(L120-L138) `VoxelCanvas3D`(L140-L166) -> `stageCellForTriangle`:L121-137, `rawCenter`:L126-132, `createState`:L165-165, `initState`:L193-198, `didUpdateWidget`:L201-211, `_loadGlbMesh`:L213-245, `dispose`:L248-251, `_onTick`:L253-270, +11 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/platform_build_test.dart`** (41L): -> `main`:L7-41
- **`test/widget_test.dart`** (166L): -> `main`:L12-166, `start`:L60-65, `tapCell`:L67-74
