class TripItemInput {
  const TripItemInput({
    required this.locationId,
    this.duration,
    this.arrivalTime,
    this.departureTime,
  });

  final int locationId;
  final String? duration;
  final String? arrivalTime;
  final String? departureTime;

  Map<String, dynamic> toJson() {
    if (locationId <= 0) {
      throw const FormatException('Địa điểm không hợp lệ.');
    }
    final durationText = duration?.trim();
    if (durationText != null && durationText.length > 32) {
      throw const FormatException('Thời lượng tối đa 32 ký tự.');
    }
    final timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
    for (final time in [arrivalTime, departureTime]) {
      if (time != null && !timePattern.hasMatch(time)) {
        throw const FormatException('Giờ cần đúng định dạng HH:mm.');
      }
    }
    if (arrivalTime != null &&
        departureTime != null &&
        departureTime!.compareTo(arrivalTime!) < 0) {
      throw const FormatException('Giờ rời đi cần sau giờ đến trong ngày.');
    }
    return {
      'location_id': locationId,
      if (durationText != null && durationText.isNotEmpty)
        'duration': durationText,
      if (arrivalTime != null) 'arrival_time': arrivalTime,
      if (departureTime != null) 'departure_time': departureTime,
    };
  }
}
