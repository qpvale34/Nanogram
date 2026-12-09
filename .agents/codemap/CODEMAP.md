# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 11 source files | 5105 lines | ~42,740 raw tokens | 142 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (485L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (122L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L122) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-121
- **`lib/screens/puzzle_screen.dart`** (776L): `PuzzleScreen`(L9-L36) `_PuzzleScreenState`(L38-L776) -> `_puzzles`:L25-30, `createState`:L35-35, `initState`:L65-81, `didUpdateWidget`:L84-89, `_initPuzzleState`:L91-114, `dispose`:L117-120, `_confirmedCount`:L122-122, `_remainingOreCounts`:L124-149, +12 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (1096L): `SideLayerRail`(L9-L143) `ElectronicsWorkbench`(L149-L536) `_MoldedOreTray`(L538-L641) `_OwonMiniMultimeter`(L643-L763) -> `_draftCountForLayer`:L25-33, `build`:L36-142, `build`:L186-186, `build`:L556-640, `build`:L661-762, `paint`:L769-845, `shouldRepaint`:L848-848, `paint`:L870-999, +4 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (723L): `GlbMaterial`(L9-L59) `GlbTriangle`(L61-L73) `GlbMeshData`(L75-L93) `GlbLoader`(L95-L393) -> `vertexCount`:L90-90, `triangleCount`:L91-91, `materialCount`:L92-92, `fromAsset`:L96-101, `processMesh`:L190-255, `_linearToSrgb`:L338-341, `_readVec3Accessor`:L343-365, `_readScalarIntAccessor`:L367-392, +10 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1230L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `TrophyGrid`(L120-L138) `VoxelCanvas3D`(L140-L166) -> `stageCellForTriangle`:L121-137, `rawCenter`:L126-132, `createState`:L165-165, `initState`:L193-198, `didUpdateWidget`:L201-209, `_loadGlbMesh`:L211-243, `dispose`:L246-249, `_onTick`:L251-271, +14 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (195L): -> `main`:L11-195
