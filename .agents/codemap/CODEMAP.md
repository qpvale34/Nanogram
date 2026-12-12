# Reklam Getirisi Uygulamasi Structural Codemap (Auto-Generated)

- **Scope**: 24 source files | 10407 lines | ~79,233 raw tokens | 302 symbols
- **Rule**: Read this map or query `reklam_getirisi_uygulamasi-codemap` MCP / `scripts/codemap_indexer.py --query <term>` first, then open ONLY exact `StartLine..EndLine` slices with `read_file`.

## Cross-Layer Architecture Links
| Category | Identifier | Location |
|---|---|---|
| `widget_pref` | `last_player` | `lib/screens/home_shell.dart#L45` |
| `widget_pref` | `placement_style` | `lib/settings/game_settings.dart#L123` |

## Core Services (`lib/services`)
- **`lib/services/game_audio.dart`** (41L): `GameAudio`(L3-L41) -> `play`:L10-18, `configure`:L20-40
- **`lib/services/game_feedback.dart`** (24L): `GameFeedback`(L7-L24) -> `button`:L10-16, `block`:L18-23

## Models (`lib/model`)
- **`lib/models/nonogram_puzzle.dart`** (2612L): `OreType`(L3-L14) `MaterialStyle`(L16-L16) `OreTypeMeta`(L18-L243) `OreClue`(L245-L250) -> `label`:L19-42, `shortLabel`:L44-67, `seed`:L219-242, `height`:L279-279, `depth`:L280-280, `size`:L281-281, `layerTargetCells`:L283-291, `totalTargetCells`:L293-299, +7 more

## Entrypoint & Core Utils (`lib/`)
- **`lib/main.dart`** (71L): `Nanogram3DApp`(L10-L14) `_Nanogram3DAppState`(L16-L71) -> `main`:L6-8, `createState`:L13-13, `initState`:L19-22, `dispose`:L25-28, `build`:L31-45
- **`lib/screens/challenge_screen.dart`** (888L): `ChallengeMode`(L13-L13) `_GamePhase`(L15-L15) `ChallengeScreen`(L17-L25) `_ChallengeScreenState`(L27-L807) -> `createState`:L24-24, `_prefsKey`:L60-60, `initState`:L67-72, `didChangeAppLifecycleState`:L75-79, `dispose`:L82-87, `_initBoards`:L89-93, `_generateSprintBoard`:L95-102, `_loadScores`:L104-119, +17 more
- **`lib/screens/home_shell.dart`** (247L): `HomeShell`(L17-L21) `_HomeShellState`(L23-L247) -> `createState`:L20-20, `_collectionKey`:L26-26, `initState`:L35-39, `_loadCollection`:L41-53, `_saveCollection`:L55-66, `_onPuzzleSolved`:L68-72, `didChangeDependencies`:L75-79, `_playChallenge`:L82-97, +7 more
- **`lib/screens/legal_screen.dart`** (105L): `LegalScreen`(L5-L52) `_LegalCard`(L54-L105) -> `build`:L9-51, `build`:L68-104
- **`lib/screens/menu_screen.dart`** (195L): `MenuScreen`(L13-L195) -> `_choose`:L28-79, `build`:L82-194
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
- **`test/challenge_test.dart`** (56L): -> `main`:L6-56
- **`test/menu_settings_test.dart`** (79L): -> `main`:L8-79
- **`test/platform_build_test.dart`** (101L): -> `main`:L9-101
- **`test/widget_test.dart`** (213L): -> `main`:L16-213, `start`:L64-80, `tapCell`:L82-89
