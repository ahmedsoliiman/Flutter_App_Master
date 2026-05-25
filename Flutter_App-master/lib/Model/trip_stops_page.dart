class TripStopModel {
  final int stopId;
  final int stopOrder;
  final int tripId;
  final int stationId;
  final String arrivalTime;
  final String departureTime;

  TripStopModel({
    required this.stopId,
    required this.stopOrder,
    required this.tripId,
    required this.stationId,
    required this.arrivalTime,
    required this.departureTime,
  });

  factory TripStopModel.fromJson(Map<String, dynamic> json) {
    return TripStopModel(
      stopId: json['Stop_ID']?? 0,
      stopOrder: json['Stop_Order']?? 0,
      tripId: json['Trip_ID']?? 0,
      stationId: json['StationID'] ?? '',
      arrivalTime: json['Arrival_Time'] ?? '',
      departureTime: json['Departure_Time'] ?? '',
    );
  }
}