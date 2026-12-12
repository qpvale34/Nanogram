# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 20 source files | 7117 lines | ~53,676 raw tokens | 227 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (41L): `GameAudio`(L3-L41) -> `play`:L10-18, `configure`:L20-40
- **`lib/services/game_feedback.dart`** (24L): `GameFeedback`(L7-L24) -> `button`:L10-16, `block`:L18-23

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (1866L): `OreType`(L3-L14) `MaterialStyle`(L16-L16) `OreTypeMeta`(L18-L243) `OreClue`(L245-L250) -> `label`:L19-42, `shortLabel`:L44-67, `seed`:L219-242, `height`:L279-279, `depth`:L280-280, `size`:L281-281, `layerTargetCells`:L283-291, `totalTargetCells`:L293-299, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/home_shell.dart`** (181L): `HomeShell`(L14-L18) `_HomeShellState`(L20-L181) -> `createState`:L17-17, `initState`:L30-34, `_loadCollection`:L36-46, `_saveCollection`:L48-57, `_onPuzzleSolved`:L59-63, `didChangeDependencies`:L66-70, `_onTempo`:L74-78, `_syncAudio`:L80-88, +5 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (127L): `MenuScreen`(L10-L127) -> `build`:L25-126
- **`lib/screens/puzzle_screen.dart`** (617L): `PuzzleScreen`(L16-L47) `_PuzzleScreenState`(L49-L617) -> `_puzzles`:L36-41, `createState`:L46-46, `_time`:L63-64, `_tempo`:L65-68, `_runClock`:L69-77, `_record`:L79-93, `initState`:L114-149, `didUpdateWidget`:L152-158, +14 more
- **`lib/screens/settings_screen.dart`** (496L): `SettingsScreen`(L13-L108) `_AudioSettingsPage`(L110-L162) `_InteractionSettingsPage`(L164-L246) `_ColorsSettingsPage`(L248-L311) -> `_shareApp`:L18-29, `_openSubpage`:L31-34, `build`:L37-107, `build`:L114-161, `build`:L168-245, `build`:L252-310, `_copySupportUrl`:L316-325, `build`:L328-397, +2 more
- **`lib/settings/game_settings.dart`** (206L): `GameAccent`(L4-L14) `GameSettings`(L17-L79) `GameSettingsController`(L81-L185) `GameSettingsScope`(L187-L206) -> `hashCode`:L70-78, `load`:L92-119, `_save`:L121-134, `setEffectsVolume`:L136-141, `setMenuMusicVolume`:L143-148, `setMusicVolume`:L150-155, `setMenuHapticsEnabled`:L157-161, `setHapticsEnabled`:L163-167, +3 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/neon_menu_button.dart`** (78L): `NeonMenuButton`(L3-L78) -> `build`:L20-77
- **`lib/widgets/workbench_board.dart`** (419L): `_BenchAction`(L6-L6) `ElectronicsWorkbench`(L8-L34) `_ElectronicsWorkbenchState`(L36-L274) `_MoldedOreTray`(L276-L383) -> `createState`:L33-33, `_showPreview`:L41-65, `_releasePreview`:L67-69, `_hidePreview`:L71-75, `didUpdateWidget`:L78-83, `deactivate`:L86-89, `dispose`:L92-95, `build`:L98-273, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (1031L): `GlbMaterial`(L68-L167) `GlbTriangle`(L169-L181) `GlbMeshData`(L183-L203) `GlbLoader`(L205-L516) -> `paintTrophySurface`:L11-66, `trophyPaintOrder`:L83-89, `vertexCount`:L200-200, `triangleCount`:L201-201, `materialCount`:L202-202, `fromAsset`:L207-208, `_readAsset`:L210-224, `processMesh`:L313-378, +19 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1065L): `DebrisParticle`(L12-L28) `VoxelExplosionState`(L30-L117) `VoxelCanvas3D`(L119-L143) `VoxelCanvas3DState`(L145-L463) -> `createState`:L142-142, `initState`:L171-176, `didUpdateWidget`:L179-189, `_loadGlbMesh`:L191-237, `dispose`:L240-243, `_onTick`:L245-249, `_toggleRotation`:L251-259, `resetCamera`:L261-267, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (183L): `MainActivity`(L11-L183) -> `configureFlutterEngine`:L28-54, `initSoundPool`:L56-84, `playCue`:L86-91, `configureAudio`:L93-109, `releaseAmbiencePlayer`:L111-118, `applyAmbienceSpeed`:L120-130, `updateAmbienceState`:L132-159, `onPause`:L161-166, +2 more

## Unit & Integration Tests (`test/`)
- **`test/menu_settings_test.dart`** (70L): -> `main`:L8-70
- **`test/platform_build_test.dart`** (101L): -> `main`:L9-101
- **`test/widget_test.dart`** (193L): -> `main`:L13-193, `start`:L61-68, `tapCell`:L70-77
