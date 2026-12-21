/// Presentation-only helpers. Keep Firestore IDs and HH:mm storage unchanged.
String formatClock(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return value;
  final hour = int.tryParse(parts.first);
  final minute = int.tryParse(parts.last);
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return value;
  }
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
}

String formatHours(String opening, String closing) =>
    '${formatClock(opening)} – ${formatClock(closing)}';

/// A compact display label, NOT a unique key. Full ID remains available in detail.
String orderDisplayReference(String id) {
  final prefix = id.length > 8 ? id.substring(0, 8) : id;
  return 'UF-${prefix.toUpperCase()}';
}
