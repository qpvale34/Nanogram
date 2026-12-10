# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 12 source files | 3882 lines | ~30,712 raw tokens | 149 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (485L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (39L): `Nanogram3DApp`(L9-L39) -> `main`:L5-7, `build`:L13-38
- **`lib/screens/home_shell.dart`** (78L): `HomeShell`(L6-L11) `_HomeShellState`(L13-L78) -> `createState`:L10-10, `_onPuzzleSolved`:L16-20, `build`:L23-77
- **`lib/screens/puzzle_screen.dart`** (482L): `PuzzleScreen`(L11-L36) `_PuzzleScreenState`(L38-L482) -> `_puzzles`:L25-30, `createState`:L35-35, `initState`:L63-88, `didUpdateWidget`:L91-96, `_initPuzzleState`:L98-112, `dispose`:L115-120, `_remainingOreCounts`:L122-130, `_selectPuzzle`:L132-138, +9 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (381L): `_BenchAction`(L6-L6) `ElectronicsWorkbench`(L8-L34) `_ElectronicsWorkbenchState`(L36-L236) `_MoldedOreTray`(L238-L345) -> `createState`:L33-33, `_showPreview`:L41-65, `_releasePreview`:L67-69, `_hidePreview`:L71-75, `didUpdateWidget`:L78-83, `deactivate`:L86-89, `dispose`:L92-95, `build`:L98-235, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (887L): `GlbMaterial`(L11-L71) `GlbTriangle`(L73-L85) `GlbMeshData`(L87-L105) `GlbLoader`(L107-L409) -> `trophyPaintOrder`:L26-32, `vertexCount`:L102-102, `triangleCount`:L103-103, `materialCount`:L104-104, `fromAsset`:L109-110, `_readAsset`:L112-117, `processMesh`:L206-271, `_linearToSrgb`:L354-357, +18 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1034L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `VoxelCanvas3D`(L119-L143) `VoxelCanvas3DState`(L145-L454) -> `createState`:L142-142, `initState`:L171-176, `didUpdateWidget`:L179-189, `_loadGlbMesh`:L191-231, `dispose`:L234-237, `_onTick`:L239-243, `_toggleRotation`:L245-253, `resetCamera`:L255-261, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (5L): `MainActivity`(L5-L5)

## Unit & Integration Tests (`test/`)
- **`test/platform_build_test.dart`** (73L): -> `main`:L8-73
- **`test/widget_test.dart`** (175L): -> `main`:L12-175, `start`:L60-65, `tapCell`:L67-74
