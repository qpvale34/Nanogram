# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 11 source files | 4459 lines | ~37,093 raw tokens | 135 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (462L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L312) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `size`:L171-171, `layerTargetCells`:L173-181, `totalTargetCells`:L183-189, `requiredOreCountsForLayer`:L207-217, +5 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (122L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L122) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-121
- **`lib/screens/puzzle_screen.dart`** (770L): `PuzzleScreen`(L10-L37) `_PuzzleScreenState`(L39-L770) -> `_puzzles`:L26-31, `createState`:L36-36, `initState`:L66-82, `didUpdateWidget`:L85-90, `_initPuzzleState`:L92-114, `dispose`:L117-120, `_confirmedCount`:L122-122, `_remainingOreCounts`:L124-148, +12 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63
- **`lib/widgets/minecraft_hud.dart`** (398L): `MinecraftOreCubeIcon`(L5-L39) `_OreCubePainter`(L41-L94) `MinecraftStatusBars`(L96-L177) `MinecraftHotbar`(L179-L290) -> `build`:L12-38, `paint`:L47-89, `shouldRepaint`:L92-93, `build`:L109-176, `build`:L192-289, `createState`:L298-298, `_updateFromLocal`:L304-318, `_reset`:L320-325, +1 more
- **`lib/widgets/workbench_board.dart`** (482L): `SideLayerRail`(L8-L142) `WorkbenchBoard`(L144-L446) `_ClueBadge`(L448-L482) -> `_draftCountForLayer`:L24-32, `build`:L35-141, `build`:L171-171, `build`:L455-481

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (712L): `GlbMaterial`(L9-L19) `GlbTriangle`(L21-L33) `GlbMeshData`(L35-L49) `GlbLoader`(L51-L345) -> `vertexCount`:L46-46, `triangleCount`:L47-47, `materialCount`:L48-48, `fromAsset`:L52-57, `processMesh`:L145-210, `_linearToSrgb`:L290-293, `_readVec3Accessor`:L295-317, `_readScalarIntAccessor`:L319-344, +10 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1004L): `DebrisParticle`(L10-L26) `VoxelExplosionState`(L28-L109) `VoxelCanvas3D`(L111-L137) `VoxelCanvas3DState`(L139-L389) -> `createState`:L136-136, `_targetFocusY`:L159-161, `initState`:L164-168, `didUpdateWidget`:L171-176, `dispose`:L179-182, `_onTick`:L184-210, `resetCamera`:L212-218, `_handleTapUp`:L264-308, +13 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (134L): -> `main`:L8-134
