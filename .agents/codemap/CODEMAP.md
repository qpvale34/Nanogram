# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 32 source files | 11323 lines | ~86,683 raw tokens | 339 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|
| `widget_pref` | `last_player` | `lib/screens/home_shell.dart#L45` |
| `widget_pref` | `free_player` | `lib/screens/home_shell.dart#L46` |
| `widget_pref` | `placement_style` | `lib/settings/game_settings.dart#L123` |
| `widget_pref` | `unrelated_key` | `test/free_store_test.dart#L69` |

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (41L): `GameAudio`(L3-L41) -> `play`:L10-18, `configure`:L20-40
- **`lib/services/game_feedback.dart`** (24L): `GameFeedback`(L7-L24) -> `button`:L10-16, `block`:L18-23

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (2612L): `OreType`(L3-L14) `MaterialStyle`(L16-L16) `OreTypeMeta`(L18-L243) `OreClue`(L245-L250) -> `label`:L19-42, `shortLabel`:L44-67, `seed`:L219-242, `height`:L279-279, `depth`:L280-280, `size`:L281-281, `layerTargetCells`:L283-291, `totalTargetCells`:L293-299, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/free/blueprints.dart`** (294L):
- **`lib/free/free_model.dart`** (31L): `BlockShape`(L3-L3) `ShapeName`(L5-L15) `PieceTool`(L22-L24) `Blueprint`(L26-L31) -> `label`:L6-14
- **`lib/free/free_screen.dart`** (687L): `FreeScreen`(L21-L26) `_FreeScreenState`(L28-L687) -> `createState`:L25-25, `placed`:L37-37, `complete`:L38-38, `initState`:L50-53, `dispose`:L56-59, `_load`:L61-76, `_track`:L78-97, `_updateTools`:L99-110, +9 more
- **`lib/free/free_store.dart`** (130L): `FreeStore`(L7-L130) -> `_lastModelKey`:L15-15, `_modelKey`:L17-18, `_persist`:L20-24, `_enqueue`:L26-31, `_drainWrites`:L33-38, `_decodeCells`:L52-79, `save`:L81-93, `delete`:L95-104, +3 more
- **`lib/free/free_view.dart`** (329L): `ViewSide`(L9-L20) `_Camera`(L22-L34) `_Surface`(L36-L40) `_Layer`(L99-L105) -> `_surfaces`:L42-59, `_paintBlock`:L61-97, `paint`:L165-185, `shouldRepaint`:L188-192, `build`:L199-201, `paint`:L212-225, `shouldRepaint`:L228-228, `createState`:L246-246, +3 more
- **`lib/free/solid.dart`** (107L): `V`(L7-L22) `Facet`(L24-L31) -> `dot`:L13-13, `solid`:L34-106, `add`:L38-39, `sides`:L40-45, `extrude`:L48-56, `radial`:L58-58
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/home_shell.dart`** (246L): `HomeShell`(L17-L21) `_HomeShellState`(L23-L246) -> `createState`:L20-20, `_collectionKey`:L26-26, `initState`:L35-39, `_loadCollection`:L41-54, `_saveCollection`:L56-67, `_onPuzzleSolved`:L69-73, `didChangeDependencies`:L76-80, `_playFree`:L84-98, +7 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (145L): `MenuScreen`(L12-L145) -> `build`:L29-144
- **`lib/screens/player_screen.dart`** (608L): `_PlayerNameDialog`(L75-L82) `_PlayerNameDialogState`(L84-L272) `_OreLetterCube`(L274-L349) `_LeaderboardEntry`(L351-L363) -> `_toTurkishUpper`:L40-53, `_normalizeInitialName`:L55-63, `askPlayerName`:L65-73, `createState`:L81-81, `_onLetterTap`:L90-96, `_onBackspace`:L98-106, `_onSubmit`:L108-112, `_puzzleIdForIndex`:L114-116, +4 more
- **`lib/screens/puzzle_screen.dart`** (648L): `PuzzleScreen`(L18-L51) `_PuzzleScreenState`(L53-L648) -> `_puzzles`:L40-45, `createState`:L50-50, `_time`:L68-69, `_tempo`:L70-73, `_runClock`:L74-82, `_record`:L84-100, `initState`:L121-154, `didUpdateWidget`:L157-163, +14 more
- **`lib/screens/settings_screen.dart`** (563L): `SettingsScreen`(L15-L126) `_AudioSettingsPage`(L128-L180) `_InteractionSettingsPage`(L182-L264) `_ColorsSettingsPage`(L266-L309) -> `_shareApp`:L20-31, `_openSubpage`:L33-36, `build`:L39-125, `build`:L132-179, `build`:L186-263, `build`:L270-308, `_copySupportUrl`:L314-323, `build`:L326-395, +3 more
- **`lib/settings/game_settings.dart`** (223L): `GameAccent`(L4-L14) `PlacementStyle`(L16-L16) `GameSettings`(L19-L87) `GameSettingsController`(L89-L202) -> `hashCode`:L77-86, `load`:L100-130, `_save`:L132-146, `setEffectsVolume`:L148-153, `setMenuMusicVolume`:L155-160, `setMusicVolume`:L162-167, `setMenuHapticsEnabled`:L169-173, `setHapticsEnabled`:L175-179, +4 more
- **`lib/widgets/confetti_overlay.dart`** (140L): `ConfettiOverlay`(L5-L10) `_ConfettiOverlayState`(L12-L73) `_ConfettiParticle`(L75-L95) `_ConfettiPainter`(L97-L140) -> `createState`:L9-9, `initState`:L27-48, `dispose`:L51-54, `build`:L57-72, `paint`:L104-134, `shouldRepaint`:L137-139
- **`lib/widgets/gold_cup.dart`** (245L): `GoldCup`(L5-L15) `_VoxelTone`(L17-L17) `_Voxel`(L19-L26) `_GoldCupPainter`(L28-L245) -> `build`:L9-14, `_buildTrophyVoxels`:L33-109, `paint`:L112-154, `_drawVoxel`:L156-220, `_drawGlint`:L222-241, `shouldRepaint`:L244-244
- **`lib/widgets/minecraft_hud.dart`** (103L): `MinecraftOreCubeIcon`(L6-L40) `_OreCubePainter`(L42-L103) -> `build`:L13-39, `paint`:L48-98, `shouldRepaint`:L101-102
- **`lib/widgets/neon_menu_button.dart`** (78L): `NeonMenuButton`(L3-L78) -> `build`:L20-77
- **`lib/widgets/workbench_board.dart`** (420L): `_BenchAction`(L7-L7) `ElectronicsWorkbench`(L9-L35) `_ElectronicsWorkbenchState`(L37-L275) `_MoldedOreTray`(L277-L384) -> `createState`:L34-34, `_showPreview`:L42-65, `_releasePreview`:L67-69, `_hidePreview`:L71-76, `didUpdateWidget`:L79-84, `deactivate`:L87-90, `dispose`:L93-96, `build`:L99-274, +3 more

## UI Screens & Widgets (`lib/view`)
- **`lib/viewer/glb_3d_viewer.dart`** (1103L): `GlbMaterial`(L69-L206) `GlbTriangle`(L208-L220) `GlbMeshData`(L222-L242) `GlbLoader`(L244-L555) -> `paintTrophySurface`:L12-67, `trophyPaintOrder`:L84-90, `vertexCount`:L239-239, `triangleCount`:L240-240, `materialCount`:L241-241, `fromAsset`:L246-247, `_readAsset`:L249-263, `processMesh`:L352-417, +19 more
- **`lib/viewer/voxel_canvas_3d.dart`** (1216L): `DebrisParticle`(L14-L30) `VoxelExplosionState`(L32-L119) `VoxelCanvas3D`(L121-L150) `VoxelCanvas3DState`(L152-L513) -> `createState`:L149-149, `initState`:L181-186, `didUpdateWidget`:L189-200, `_loadGlbMesh`:L202-248, `dispose`:L251-254, `_onTick`:L256-260, `_toggleRotation`:L262-270, `resetCamera`:L272-279, +13 more

## Native Android Kotlin (`android/.../reklam_getirisi_uygulamasi`)
- **`android/app/src/main/kotlin/com/reklamgetirisi/reklam_getirisi_uygulamasi/MainActivity.kt`** (428L): `MainActivity`(L21-L428) -> `configureFlutterEngine`:L43-69, `initSoundPool`:L71-99, `playCue`:L101-106, `configureAudio`:L108-124, `releaseAmbiencePlayer`:L126-144, `applyAmbienceSpeed`:L146-158, `applyAmbienceVolume`:L160-170, `decodeRawToPcm`:L178-286, +6 more

## Unit & Integration Tests (`test/`)
- **`test/blueprints_test.dart`** (128L): -> `_isReachable`:L7-37, `main`:L39-128
- **`test/free_projection_test.dart`** (27L): -> `main`:L7-27
- **`test/free_screen_test.dart`** (86L): -> `main`:L8-86
- **`test/free_store_test.dart`** (92L): -> `main`:L7-92
- **`test/menu_settings_test.dart`** (79L): -> `main`:L8-79
- **`test/platform_build_test.dart`** (101L): -> `main`:L9-101
- **`test/widget_test.dart`** (213L): -> `main`:L16-213, `start`:L64-80, `tapCell`:L82-89
