class Trip {
  final int tripId;
  final int trainId;
  final String from;
  final String to;
  final String? date;

  Trip({
    required this.tripId,
    required this.trainId,
    required this.from,
    required this.to,
    this.date,
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      tripId: json['Trip_ID'] ?? 0,
      trainId: json['Train_ID'] ?? 0,
      from: json['From'],
      to: json['To'],
      date: json['Date']?.toString(),
    );
  }
}