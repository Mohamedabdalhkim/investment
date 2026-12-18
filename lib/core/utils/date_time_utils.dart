DateTime parseApiDateTime(dynamic raw, {required String fieldName}) {
  if (raw is DateTime) {
    return raw.isUtc ? raw.toLocal() : raw;
  }
  if (raw is! String || raw.trim().isEmpty) {
    throw FormatException('Missing required API timestamp: $fieldName');
  }

  final value = raw.trim();
  final parsed = DateTime.parse(value);
  final hasExplicitOffset =
      value.endsWith('Z') ||
      value.toUpperCase().endsWith('UTC') ||
      RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(value);

  if (hasExplicitOffset) {
    return parsed.toLocal();
  }

  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  ).toLocal();
}

String formatRelativeTime(DateTime dateTime, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  var difference = reference.difference(dateTime);
  if (difference.isNegative) {
    difference = Duration.zero;
  }

  if (difference.inSeconds < 60) {
    return 'Just now';
  }
  if (difference.inMinutes < 60) {
    final minutes = difference.inMinutes;
    return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
  }
  if (difference.inHours < 24) {
    final hours = difference.inHours;
    return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
  }
  final days = difference.inDays;
  return '$days ${days == 1 ? 'day' : 'days'} ago';
}
