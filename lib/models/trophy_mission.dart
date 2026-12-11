import 'nonogram_puzzle.dart';

class TrophyMission {
  const TrophyMission({
    required this.puzzleId,
    required this.stageNumber,
    required this.totalStages,
    required this.title,
    required this.target,
    this.progress = 0,
    this.placedOres = const <OreType>{},
  });

  final String puzzleId;
  final int stageNumber;
  final int totalStages;
  final String title;
  final int target;
  final int progress;
  final Set<OreType> placedOres;

  bool get isCompleted => progress >= target;

  String get stageLabel => 'Aşama $stageNumber/$totalStages';

  String get progressLabel => '$progress/$target';

  factory TrophyMission.forPuzzle(
    String puzzleId, {
    int stageNumber = 1,
    int totalStages = 3,
  }) {
    switch (puzzleId) {
      case 'heart':
        return TrophyMission(
          puzzleId: puzzleId,
          stageNumber: stageNumber,
          totalStages: totalStages,
          title: 'İlk 3 doğru',
          target: 3,
        );
      case 'crystal':
        return TrophyMission(
          puzzleId: puzzleId,
          stageNumber: 2,
          totalStages: totalStages,
          title: '4 seri yap',
          target: 4,
        );
      case 'crown':
        return TrophyMission(
          puzzleId: puzzleId,
          stageNumber: 3,
          totalStages: totalStages,
          title: '3 farklı cevher',
          target: 3,
        );
      default:
        return TrophyMission(
          puzzleId: puzzleId,
          stageNumber: stageNumber,
          totalStages: totalStages,
          title: 'İlk 3 doğru',
          target: 3,
        );
    }
  }

  TrophyMission onCorrectPlacement(OreType ore) {
    if (isCompleted) return this;
    if (puzzleId == 'crown') {
      final nextOres = <OreType>{...placedOres, ore};
      final nextProgress = nextOres.length.clamp(0, target);
      return TrophyMission(
        puzzleId: puzzleId,
        stageNumber: stageNumber,
        totalStages: totalStages,
        title: title,
        target: target,
        progress: nextProgress,
        placedOres: nextOres,
      );
    }
    return TrophyMission(
      puzzleId: puzzleId,
      stageNumber: stageNumber,
      totalStages: totalStages,
      title: title,
      target: target,
      progress: (progress + 1).clamp(0, target),
      placedOres: placedOres,
    );
  }

  TrophyMission onWrongPlacement() {
    if (isCompleted) return this;
    if (puzzleId == 'crystal') {
      return TrophyMission(
        puzzleId: puzzleId,
        stageNumber: stageNumber,
        totalStages: totalStages,
        title: title,
        target: target,
        progress: 0,
        placedOres: placedOres,
      );
    }
    return this;
  }
}
