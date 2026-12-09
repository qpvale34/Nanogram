# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 12 source files | 5244 lines | ~44,731 raw tokens | 148 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (485L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (123L): `HomeShell`(L7-L12) `_HomeShellState`(L14-L123) -> `createState`:L11-11, `_onPuzzleSolved`:L19-23, `_openShowcase`:L25-30, `build`:L33-122
- **`lib/screens/puzzle_screen.dart`** (868L): `PuzzleScreen`(L11-L38) `_PuzzleScreenState`(L40-L868) -> `_puzzles`:L27-32, `createState`:L37-37, `initState`:L70-86, `didUpdateWidget`:L89-94, `_initPuzzleState`:L96-122, `dispose`:L125-129, `_confirmedCount`:L131-131, `_remainingOreCounts`:L133-158, +12 more
- **`lib/screens/showcase_screen.dart`** (331L): `ShowcaseScreen`(L6-L20) `_ShowcaseScreenState`(L22-L331) -> `createState`:L19-19, `initState`:L32-41, `didUpdateWidget`:L44-58, `build`:L63-63
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (918L): `ElectronicsWorkbench`(L12-L480) `_MoldedOreTray`(L482-L585) `_EsdMatSurfacePainter`(L589-L671) `_HollowCubeFramePainter`(L676-L825) -> `build`:L51-51, `build`:L500-584, `paint`:L591-667, `shouldRepaint`:L670-670, `paint`:L692-821, `shouldRepaint`:L824-824, `paint`:L833-878, `shouldRepaint`:L881-881, +1 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (743L): `GlbMaterial`(L9-L69) `GlbTriangle`(L71-L83) `GlbMeshData`(L85-L103) `GlbLoader`(L105-L403) -> `trophyPaintOrder`:L24-30, `vertexCount`:L100-100, `triangleCount`:L101-101, `materialCount`:L102-102, `fromAsset`:L106-111, `processMesh`:L200-265, `_linearToSrgb`:L348-351, `_readVec3Accessor`:L353-375, +11 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1245L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `TrophyGrid`(L120-L138) `VoxelCanvas3D`(L140-L166) -> `stageCellForTriangle`:L121-137, `rawCenter`:L126-132, `createState`:L165-165, `initState`:L193-198, `didUpdateWidget`:L201-211, `_loadGlbMesh`:L213-245, `dispose`:L248-251, `_onTick`:L253-270, +14 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/widget_test.dart`** (244L): -> `main`:L12-244
