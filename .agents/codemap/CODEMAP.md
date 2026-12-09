# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 11 source files | 4904 lines | ~40,990 raw tokens | 140 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (497L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (122L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L122) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-121
- **`lib/screens/puzzle_screen.dart`** (776L): `PuzzleScreen`(L9-L36) `_PuzzleScreenState`(L38-L776) -> `_puzzles`:L25-30, `createState`:L35-35, `initState`:L65-81, `didUpdateWidget`:L84-89, `_initPuzzleState`:L91-114, `dispose`:L117-120, `_confirmedCount`:L122-122, `_remainingOreCounts`:L124-149, +12 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (1096L): `SideLayerRail`(L9-L143) `ElectronicsWorkbench`(L149-L536) `_MoldedOreTray`(L538-L641) `_OwonMiniMultimeter`(L643-L763) -> `_draftCountForLayer`:L25-33, `build`:L36-142, `build`:L186-186, `build`:L556-640, `build`:L661-762, `paint`:L769-845, `shouldRepaint`:L848-848, `paint`:L870-999, +4 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (712L): `GlbMaterial`(L9-L19) `GlbTriangle`(L21-L33) `GlbMeshData`(L35-L49) `GlbLoader`(L51-L345) -> `vertexCount`:L46-46, `triangleCount`:L47-47, `materialCount`:L48-48, `fromAsset`:L52-57, `processMesh`:L145-210, `_linearToSrgb`:L290-293, `_readVec3Accessor`:L295-317, `_readScalarIntAccessor`:L319-344, +10 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1071L): `DebrisParticle`(L10-L26) `VoxelExplosionState`(L28-L115) `VoxelCanvas3D`(L117-L143) `VoxelCanvas3DState`(L145-L401) -> `createState`:L142-142, `_targetFocusY`:L165-167, `initState`:L170-174, `didUpdateWidget`:L177-182, `dispose`:L185-188, `_onTick`:L190-216, `resetCamera`:L218-224, `_handleTapUp`:L274-320, +13 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (152L): -> `main`:L8-152
