String _two(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.day)}.${_two(local.month)}.${local.year}';
}

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${formatDate(local)} ${_two(local.hour)}:${_two(local.minute)}';
}

/// `1250` → `1.250 ₺`, `1250.5` → `1.250,50 ₺`.
String formatPrice(num value) {
  final fixed = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
  final parts = fixed.split('.');
  final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]}.');
  return '$whole${parts.length > 1 ? ',${parts[1]}' : ''} ₺';
}

/// Accepts `1250`, `1.250`, `1250,50` and `1.250,50`.
double? parsePrice(String input) {
  var text = input.trim().replaceAll(' ', '').replaceAll('₺', '');
  if (text.contains(',')) {
    text = text.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(text)) {
    text = text.replaceAll('.', '');
  }
  final value = double.tryParse(text);
  return value == null || !value.isFinite || value < 0 ? null : value;
}

String formatDuration(int minutes) {
  if (minutes < 60) return '$minutes dakika';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours saat' : '$hours saat $rest dakika';
}

DateTime? parseTimestamp(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Lower-cases and folds Turkish letters so searches match either spelling.
String foldTurkish(String value) => value
    .trim()
    .replaceAll('İ', 'i')
    .replaceAll('I', 'ı')
    .toLowerCase()
    .replaceAll('ı', 'i')
    .replaceAll('ş', 's')
    .replaceAll('ğ', 'g')
    .replaceAll('ü', 'u')
    .replaceAll('ö', 'o')
    .replaceAll('ç', 'c');
