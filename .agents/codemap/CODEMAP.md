# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 21 source files | 8681 lines | ~65,117 raw tokens | 250 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|
| `widget_pref` | `last_player` | `lib/screens/home_shell.dart#L44` |
| `widget_pref` | `placement_style` | `lib/settings/game_settings.dart#L123` |

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (41L): `GameAudio`(L3-L41) -> `play`:L10-18, `configure`:L20-40
- **`lib/services/game_feedback.dart`** (24L): `GameFeedback`(L7-L24) -> `button`:L10-16, `block`:L18-23

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (2612L): `OreType`(L3-L14) `MaterialStyle`(L16-L16) `OreTypeMeta`(L18-L243) `OreClue`(L245-L250) -> `label`:L19-42, `shortLabel`:L44-67, `seed`:L219-242, `height`:L279-279, `depth`:L280-280, `size`:L281-281, `layerTargetCells`:L283-291, `totalTargetCells`:L293-299, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/home_shell.dart`** (219L): `HomeShell`(L16-L20) `_HomeShellState`(L22-L219) -> `createState`:L19-19, `_collectionKey`:L25-25, `initState`:L34-38, `_loadCollection`:L40-52, `_saveCollection`:L54-65, `_onPuzzleSolved`:L67-71, `didChangeDependencies`:L74-78, `_onTempo`:L82-86, +6 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (127L): `MenuScreen`(L10-L127) -> `build`:L25-126
- **`lib/screens/player_screen.dart`** (608L): `_PlayerNameDialog`(L75-L82) `_PlayerNameDialogState`(L84-L272) `_OreLetterCube`(L274-L349) `_LeaderboardEntry`(L351-L363) -> `_toTurkishUpper`:L40-53, `_normalizeInitialName`:L55-63, `askPlayerName`:L65-73, `createState`:L81-81, `_onLetterTap`:L90-96, `_onBackspace`:L98-106, `_onSubmit`:L108-112, `_puzzleIdForIndex`:L114-116, +4 more
- **`lib/screens/puzzle_screen.dart`** (621L): `PuzzleScreen`(L16-L49) `_PuzzleScreenState`(L51-L621) -> `_puzzles`:L38-43, `createState`:L48-48, `_time`:L65-66, `_tempo`:L67-70, `_runClock`:L71-79, `_record`:L81-97, `initState`:L118-153, `didUpdateWidget`:L156-162, +14 more
- **`lib/screens/settings_screen.dart`** (558L): `SettingsScreen`(L15-L126) `_AudioSettingsPage`(L128-L180) `_InteractionSettingsPage`(L182-L264) `_ColorsSettingsPage`(L266-L329) -> `_shareApp`:L20-31, `_openSubpage`:L33-36, `build`:L39-125, `build`:L132-179, `build`:L186-263, `build`:L270-328, `_copySupportUrl`:L334-343, `build`:L346-415, +3 more
- **`lib/settings/game_settings.dart`** (223L): `GameAccent`(L4-L14) `PlacementStyle`(L16-L16) `GameSettings`(L19-L87) `GameSettingsController`(L89-L202) -> `hashCode`:L77-86, `load`:L100-130, `_save`:L132-146, `setEffectsVolume`:L148-153, `setMenuMusicVolume`:L155-160, `setMusicVolume`:L162-167, `setMenuHapticsEnabled`:L169-173, `setHapticsEnabled`:L175-179, +4 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/neon_menu_button.dart`** (78L): `NeonMenuButton`(L3-L78) -> `build`:L20-77
- **`lib/widgets/workbench_board.dart`** (417L): `_BenchAction`(L6-L6) `ElectronicsWorkbench`(L8-L34) `_ElectronicsWorkbenchState`(L36-L272) `_MoldedOreTray`(L274-L381) -> `createState`:L33-33, `_showPreview`:L41-63, `_releasePreview`:L65-67, `_hidePreview`:L69-73, `didUpdateWidget`:L76-81, `deactivate`:L84-87, `dispose`:L90-93, `build`:L96-271, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (1037L): `GlbMaterial`(L68-L167) `GlbTriangle`(L169-L181) `GlbMeshData`(L183-L203) `GlbLoader`(L205-L516) -> `paintTrophySurface`:L11-66, `trophyPaintOrder`:L83-89, `vertexCount`:L200-200, `triangleCount`:L201-201, `materialCount`:L202-202, `fromAsset`:L207-208, `_readAsset`:L210-224, `processMesh`:L313-378, +19 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1122L): `DebrisParticle`(L13-L29) `VoxelExplosionState`(L31-L118) `VoxelCanvas3D`(L120-L144) `VoxelCanvas3DState`(L146-L489) -> `createState`:L143-143, `initState`:L175-180, `didUpdateWidget`:L183-194, `_loadGlbMesh`:L196-242, `dispose`:L245-248, `_onTick`:L250-254, `_toggleRotation`:L256-264, `resetCamera`:L266-273, +10 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (184L): `MainActivity`(L11-L184) -> `configureFlutterEngine`:L28-54, `initSoundPool`:L56-84, `playCue`:L86-91, `configureAudio`:L93-109, `releaseAmbiencePlayer`:L111-118, `applyAmbienceSpeed`:L120-130, `updateAmbienceState`:L132-160, `onPause`:L162-167, +2 more

## Unit & Integration Tests (`test/`)
- **`test/menu_settings_test.dart`** (79L): -> `main`:L8-79
- **`test/platform_build_test.dart`** (101L): -> `main`:L9-101
- **`test/widget_test.dart`** (211L): -> `main`:L15-211, `start`:L63-79, `tapCell`:L81-88
