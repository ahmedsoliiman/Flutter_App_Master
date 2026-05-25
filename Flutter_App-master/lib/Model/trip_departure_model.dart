class TripDeparture {
  final int departureID;
  final String arrivalTime;
  final String departureTime;
  final int stationID;
  final int tripID;

  TripDeparture({
    required this.departureID,
    required this.arrivalTime,
    required this.departureTime,
    required this.stationID,
    required this.tripID,
  });

  factory TripDeparture.fromJson(Map<String, dynamic> json) {
    return TripDeparture(
      departureID: json['DepartureID'],
      arrivalTime: json['ArrivalTime'],
      departureTime: json['DepartureTime'],
      stationID: json['StationID'],
      tripID: json['Trip_ID'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'DepartureID': departureID,
      'ArrivalTime': arrivalTime,
      'DepartureTime': departureTime,
      'StationID': stationID,
      'Trip_ID': tripID,
    };
  }
}