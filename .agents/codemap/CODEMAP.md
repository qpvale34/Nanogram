# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 10 source files | 3909 lines | ~29,745 raw tokens | 121 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (462L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L312) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `size`:L171-171, `layerTargetCells`:L173-181, `totalTargetCells`:L183-189, `requiredOreCountsForLayer`:L207-217, +5 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (116L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L116) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-115
- **`lib/screens/puzzle_screen.dart`** (570L): `PuzzleScreen`(L9-L25) `_PuzzleScreenState`(L27-L570) -> `createState`:L24-24, `initState`:L55-71, `dispose`:L74-78, `_initPuzzleState`:L80-104, `_selectPuzzle`:L106-111, `_onCellTap`:L113-172, `_useHint`:L174-189, `_quickSolve`:L191-212, +3 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63
- **`lib/widgets/minecraft_hud.dart`** (398L): `MinecraftOreCubeIcon`(L5-L39) `_OreCubePainter`(L41-L94) `MinecraftStatusBars`(L96-L177) `MinecraftHotbar`(L179-L290) -> `build`:L12-38, `paint`:L47-89, `shouldRepaint`:L92-93, `build`:L109-176, `build`:L192-289, `createState`:L298-298, `_updateFromLocal`:L304-318, `_reset`:L320-325, +1 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (712L): `GlbMaterial`(L9-L19) `GlbTriangle`(L21-L33) `GlbMeshData`(L35-L49) `GlbLoader`(L51-L345) -> `vertexCount`:L46-46, `triangleCount`:L47-47, `materialCount`:L48-48, `fromAsset`:L52-57, `processMesh`:L145-210, `_linearToSrgb`:L290-293, `_readVec3Accessor`:L295-317, `_readScalarIntAccessor`:L319-344, +10 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1175L): `DebrisParticle`(L7-L25) `VoxelExplosionState`(L27-L101) `VoxelCanvas3D`(L103-L135) `VoxelCanvas3DState`(L137-L485) -> `createState`:L134-134, `initState`:L164-172, `dispose`:L175-178, `setWalkInput`:L180-183, `nudgeOrbit`:L185-189, `resetCamera`:L191-200, `_onFrame`:L210-263, `_handleTapUp`:L335-413, +16 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (101L): -> `main`:L7-101
