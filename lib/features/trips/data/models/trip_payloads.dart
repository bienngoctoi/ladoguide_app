import '../../domain/entities/trip_item_input.dart';

/// Payloads follow the trip contract in Full API.md. Dates use the device's
/// local calendar, rather than UTC, so an evening trip keeps its chosen day.
class TripPayloads {
  static String date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static Map<String, dynamic> create({
    required String name,
    String description = '',
    bool isPublic = false,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 180) {
      throw const FormatException('Tên hành trình cần từ 1 đến 180 ký tự.');
    }
    if (description.trim().length > 4000) {
      throw const FormatException('Mô tả tối đa 4.000 ký tự.');
    }
    return {
      'name': trimmedName,
      if (description.trim().isNotEmpty) 'description': description.trim(),
      'is_public': isPublic,
    };
  }

  static Map<String, dynamic> days(List<DateTime> dates, {DateTime? now}) {
    if (dates.isEmpty) {
      throw const FormatException('Chọn ít nhất một ngày.');
    }
    for (final value in dates) {
      _validateDate(value, now: now);
    }
    final values = dates.map(date).toSet().toList()..sort();
    return {'dates': values};
  }

  static Map<String, dynamic> items({
    required DateTime onDate,
    required List<TripItemInput> items,
    DateTime? now,
  }) {
    _validateDate(onDate, now: now);
    if (items.isEmpty) {
      throw const FormatException('Chọn ít nhất một địa điểm.');
    }
    return {
      'date': date(onDate),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  static void _validateDate(DateTime value, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (DateTime(value.year, value.month, value.day).isBefore(today)) {
      throw const FormatException('Ngày trong hành trình phải từ hôm nay.');
    }
  }
}
