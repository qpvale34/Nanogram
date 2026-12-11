import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/models/trophy_mission.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/mission_strip.dart';

void main() {
  test('kBuiltInPuzzles follows heart -> crystal -> crown order', () {
    expect(kBuiltInPuzzles.map((p) => p.id).toList(), <String>[
      'heart',
      'crystal',
      'crown',
    ]);
  });

  test('heart mission counts first 3 correct placements', () {
    var mission = TrophyMission.forPuzzle('heart');
    expect(mission.stageLabel, 'Aşama 1/3');
    expect(mission.progressLabel, '0/3');
    expect(mission.isCompleted, isFalse);

    mission = mission.onCorrectPlacement(OreType.ruby);
    mission = mission.onCorrectPlacement(OreType.ruby);
    expect(mission.progressLabel, '2/3');
    expect(mission.isCompleted, isFalse);

    mission = mission.onCorrectPlacement(OreType.ruby);
    expect(mission.progressLabel, '3/3');
    expect(mission.isCompleted, isTrue);
  });

  test('crystal mission tracks streak of 4 and resets on error', () {
    var mission = TrophyMission.forPuzzle('crystal');
    expect(mission.stageLabel, 'Aşama 2/3');
    expect(mission.progressLabel, '0/4');

    mission = mission.onCorrectPlacement(OreType.emerald);
    mission = mission.onCorrectPlacement(OreType.sapphire);
    expect(mission.progressLabel, '2/4');

    mission = mission.onWrongPlacement();
    expect(mission.progressLabel, '0/4');
    expect(mission.isCompleted, isFalse);

    for (var i = 0; i < 4; i++) {
      mission = mission.onCorrectPlacement(OreType.emerald);
    }
    expect(mission.progressLabel, '4/4');
    expect(mission.isCompleted, isTrue);
  });

  test('crown mission tracks 3 distinct ores', () {
    var mission = TrophyMission.forPuzzle('crown');
    expect(mission.stageLabel, 'Aşama 3/3');
    expect(mission.progressLabel, '0/3');

    mission = mission.onCorrectPlacement(OreType.gold);
    mission = mission.onCorrectPlacement(OreType.gold);
    expect(mission.progressLabel, '1/3');

    mission = mission.onCorrectPlacement(OreType.sapphire);
    expect(mission.progressLabel, '2/3');

    mission = mission.onCorrectPlacement(OreType.ruby);
    expect(mission.progressLabel, '3/3');
    expect(mission.isCompleted, isTrue);
  });

  testWidgets('MissionStrip renders compactly without overflow at 360px', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: MissionStrip(
              mission: TrophyMission.forPuzzle('heart'),
              accentColor: const Color(0xFFFF3A5C),
              cueText: 'İlk hücreyi yerleştir',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Aşama 1/3'), findsOneWidget);
    expect(find.textContaining('İlk hücreyi yerleştir'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
