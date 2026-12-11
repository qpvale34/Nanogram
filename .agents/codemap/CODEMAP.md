# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 19 source files | 6088 lines | ~46,800 raw tokens | 213 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (39L): `GameAudio`(L3-L39) -> `play`:L10-18, `configure`:L20-38
- **`lib/services/game_feedback.dart`** (24L): `GameFeedback`(L7-L24) -> `button`:L10-16, `block`:L18-23

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (1194L): `OreType`(L3-L3) `MaterialStyle`(L5-L5) `OreTypeMeta`(L7-L142) `OreClue`(L144-L149) -> `label`:L8-21, `shortLabel`:L23-36, `seed`:L128-141, `height`:L178-178, `depth`:L179-179, `size`:L180-180, `layerTargetCells`:L182-190, `totalTargetCells`:L192-198, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/home_shell.dart`** (170L): `HomeShell`(L14-L18) `_HomeShellState`(L20-L170) -> `createState`:L17-17, `initState`:L30-34, `_loadCollection`:L36-46, `_saveCollection`:L48-57, `_onPuzzleSolved`:L59-63, `didChangeDependencies`:L66-70, `_syncAudio`:L72-79, `didChangeAppLifecycleState`:L82-92, +4 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (276L): `MenuScreen`(L10-L154) `_NeonMenuButton`(L156-L227) `_GlassIconAction`(L229-L276) -> `_shareApp`:L24-36, `build`:L39-153, `build`:L173-226, `build`:L244-275
- **`lib/screens/puzzle_screen.dart`** (526L): `PuzzleScreen`(L14-L41) `_PuzzleScreenState`(L43-L526) -> `_puzzles`:L30-35, `createState`:L40-40, `initState`:L68-103, `didUpdateWidget`:L106-111, `_initPuzzleState`:L113-127, `dispose`:L130-135, `_remainingOreCounts`:L137-145, `_selectPuzzle`:L147-153, +10 more
- **`lib/screens/settings_screen.dart`** (283L): `SettingsScreen`(L6-L185) `_SectionCard`(L187-L229) `_VolumeSliderTile`(L231-L283) -> `build`:L10-184, `build`:L199-228, `build`:L247-282
- **`lib/settings/game_settings.dart`** (206L): `GameAccent`(L4-L14) `GameSettings`(L17-L79) `GameSettingsController`(L81-L185) `GameSettingsScope`(L187-L206) -> `hashCode`:L70-78, `load`:L92-119, `_save`:L121-134, `setEffectsVolume`:L136-141, `setMenuMusicVolume`:L143-148, `setMusicVolume`:L150-155, `setMenuHapticsEnabled`:L157-161, `setHapticsEnabled`:L163-167, +3 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/workbench_board.dart`** (381L): `_BenchAction`(L6-L6) `ElectronicsWorkbench`(L8-L34) `_ElectronicsWorkbenchState`(L36-L236) `_MoldedOreTray`(L238-L345) -> `createState`:L33-33, `_showPreview`:L41-65, `_releasePreview`:L67-69, `_hidePreview`:L71-75, `didUpdateWidget`:L78-83, `deactivate`:L86-89, `dispose`:L92-95, `build`:L98-235, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (1022L): `GlbMaterial`(L68-L167) `GlbTriangle`(L169-L181) `GlbMeshData`(L183-L203) `GlbLoader`(L205-L516) -> `paintTrophySurface`:L11-66, `trophyPaintOrder`:L83-89, `vertexCount`:L200-200, `triangleCount`:L201-201, `materialCount`:L202-202, `fromAsset`:L207-208, `_readAsset`:L210-224, `processMesh`:L313-378, +19 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1064L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `VoxelCanvas3D`(L119-L143) `VoxelCanvas3DState`(L145-L462) -> `createState`:L142-142, `initState`:L171-176, `didUpdateWidget`:L179-189, `_loadGlbMesh`:L191-236, `dispose`:L239-242, `_onTick`:L244-248, `_toggleRotation`:L250-258, `resetCamera`:L260-266, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (152L): `MainActivity`(L10-L152) -> `configureFlutterEngine`:L26-51, `initSoundPool`:L53-81, `playCue`:L83-88, `configureAudio`:L90-99, `releaseAmbiencePlayer`:L101-108, `updateAmbienceState`:L110-128, `onPause`:L130-135, `onResume`:L137-142, +1 more

## Unit & Integration Tests (`test/`)
- **`test/menu_settings_test.dart`** (57L): -> `main`:L8-57
- **`test/platform_build_test.dart`** (82L): -> `main`:L8-82
- **`test/widget_test.dart`** (193L): -> `main`:L13-193, `start`:L61-68, `tapCell`:L70-77
