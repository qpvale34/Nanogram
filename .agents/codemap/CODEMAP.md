# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 21 source files | 5424 lines | ~43,112 raw tokens | 207 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (37L): `GameAudio`(L3-L37) -> `play`:L10-18, `configure`:L20-36

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (485L): `OreType`(L3-L3) `OreTypeMeta`(L5-L140) `OreClue`(L142-L147) `NonogramPuzzle`(L149-L341) -> `label`:L6-19, `shortLabel`:L21-34, `seed`:L126-139, `height`:L170-170, `depth`:L171-171, `size`:L172-172, `layerTargetCells`:L174-182, `totalTargetCells`:L184-190, +7 more
- **`lib/models/trophy_mission.dart`** (110L): `TrophyMission`(L3-L110) -> `isCompleted`:L22-22, `stageLabel`:L24-24, `progressLabel`:L26-26

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/home_shell.dart`** (136L): `HomeShell`(L13-L17) `_HomeShellState`(L19-L136) -> `createState`:L16-16, `initState`:L27-30, `_loadCollection`:L32-42, `_saveCollection`:L44-53, `_onPuzzleSolved`:L55-59, `didChangeDependencies`:L62-66, `_syncAudio`:L68-74, `_showGame`:L76-82, +2 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (324L): `MenuScreen`(L10-L281) `_MenuActionButton`(L283-L324) -> `_shareGame`:L22-33, `build`:L36-280, `build`:L297-323
- **`lib/screens/puzzle_screen.dart`** (516L): `PuzzleScreen`(L14-L39) `_PuzzleScreenState`(L41-L516) -> `_puzzles`:L28-33, `createState`:L38-38, `initState`:L68-97, `didUpdateWidget`:L100-105, `_initPuzzleState`:L107-123, `dispose`:L126-131, `_remainingOreCounts`:L133-141, `_selectPuzzle`:L143-149, +9 more
- **`lib/screens/settings_screen.dart`** (230L): `SettingsScreen`(L5-L132) `_SectionCard`(L134-L176) `_VolumeSliderTile`(L178-L230) -> `build`:L9-131, `build`:L146-175, `build`:L194-229
- **`lib/settings/game_settings.dart`** (173L): `GameAccent`(L4-L14) `GameSettings`(L17-L67) `GameSettingsController`(L69-L152) `GameSettingsScope`(L154-L173) -> `hashCode`:L60-66, `load`:L78-101, `_save`:L103-114, `setEffectsVolume`:L116-121, `setMusicVolume`:L123-128, `setHapticsEnabled`:L130-134, `setReducedMotion`:L136-140, `setAccent`:L142-146, +1 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/mission_strip.dart`** (99L): `MissionStrip`(L5-L99) -> `build`:L18-98
- **`lib/widgets/workbench_board.dart`** (427L): `_BenchAction`(L8-L8) `ElectronicsWorkbench`(L10-L40) `_ElectronicsWorkbenchState`(L42-L271) `_MoldedOreTray`(L273-L391) -> `createState`:L39-39, `_showPreview`:L47-72, `_releasePreview`:L74-76, `_hidePreview`:L78-82, `didUpdateWidget`:L85-90, `deactivate`:L93-96, `dispose`:L99-102, `build`:L105-270, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (887L): `GlbMaterial`(L11-L71) `GlbTriangle`(L73-L85) `GlbMeshData`(L87-L105) `GlbLoader`(L107-L409) -> `trophyPaintOrder`:L26-32, `vertexCount`:L102-102, `triangleCount`:L103-103, `materialCount`:L104-104, `fromAsset`:L109-110, `_readAsset`:L112-117, `processMesh`:L206-271, `_linearToSrgb`:L354-357, +18 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1044L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `VoxelCanvas3D`(L119-L143) `VoxelCanvas3DState`(L145-L455) -> `createState`:L142-142, `initState`:L171-176, `didUpdateWidget`:L179-189, `_loadGlbMesh`:L191-231, `dispose`:L234-237, `_onTick`:L239-243, `_toggleRotation`:L245-253, `resetCamera`:L255-261, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (128L): `MainActivity`(L10-L128) -> `configureFlutterEngine`:L24-48, `initSoundPool`:L50-72, `playCue`:L74-78, `configureAudio`:L80-85, `updateAmbienceState`:L87-104, `onPause`:L106-111, `onResume`:L113-118, `onDestroy`:L120-127

## Unit & Integration Tests (`test/`)
- **`test/menu_settings_test.dart`** (50L): -> `main`:L8-50
- **`test/platform_build_test.dart`** (73L): -> `main`:L8-73
- **`test/trophy_mission_test.dart`** (93L): -> `main`:L8-93
- **`test/widget_test.dart`** (193L): -> `main`:L13-193, `start`:L61-68, `tapCell`:L70-77
