import 'package:intl/intl.dart';

String ageText(DateTime dob, [DateTime? now]) {
  final today = now ?? DateTime.now();
  final days = today.difference(dob).inDays;
  if (days < 0) return 'Welcome, little one';
  if (days < 1) return 'Born today';
  if (days < 14) return '$days ${days == 1 ? 'day' : 'days'} old';
  if (days < 90) return '${days ~/ 7} weeks old';
  var months = (today.year - dob.year) * 12 + today.month - dob.month;
  if (today.day < dob.day) months--;
  if (months < 24) return '$months months old';
  return '${months ~/ 12} years old';
}

String greeting([DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String friendlyDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  if (d.inMinutes > 0) {
    return '${d.inMinutes}m ${s.toString().padLeft(2, '0')}s';
  }
  return '${d.inSeconds}s';
}

String timeAgo(DateTime then, [DateTime? now]) {
  final diff = (now ?? DateTime.now()).difference(then);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) {
    final m = diff.inMinutes % 60;
    return m == 0 ? '${diff.inHours}h ago' : '${diff.inHours}h ${m}m ago';
  }
  return '${diff.inDays}d ago';
}

String dayLabel(DateTime local, [DateTime? now]) {
  final today = now ?? DateTime.now();
  final a = DateTime(local.year, local.month, local.day);
  final b = DateTime(today.year, today.month, today.day);
  final diff = b.difference(a).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(local);
}

String clockTime(DateTime utcOrLocal) =>
    DateFormat.jm().format(utcOrLocal.toLocal());
