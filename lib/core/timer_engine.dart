class TimerEngine {
  const TimerEngine({this.defaultTarget = const Duration(minutes: 10)});

  final Duration defaultTarget;

  Duration elapsed(DateTime startedAt, DateTime now) {
    final value = now.toUtc().difference(startedAt.toUtc());
    return value.isNegative ? Duration.zero : value;
  }

  Duration target(int extensions) =>
      defaultTarget + Duration(minutes: 2 * extensions);
}

String formatDuration(Duration value) {
  final seconds = value.inSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remaining = seconds % 60;
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:'
      '${remaining.toString().padLeft(2, '0')}';
}
