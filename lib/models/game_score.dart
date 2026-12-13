int gameScore({
  required int correct,
  required int errors,
  required int seconds,
  int hints = 0,
}) =>
    (correct * 100 - errors * 50 - seconds * 2 - hints * 100).clamp(0, 999999);

double musicTempo(int seconds) => 1 + seconds.clamp(0, 120) / 1000;
