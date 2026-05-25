class Station {
  final int stationId;
  final String stationName;
  final String abbreviation;
  final String city;

  Station({
    required this.stationId,
    required this.stationName,
    required this.abbreviation,
    required this.city,
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    return Station(
      stationId: json['StationID'] ,
      stationName: json['StationName'] ,
      abbreviation: json['Abbreviation'] ,
      city: json['city'] ,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'StationID': stationId,
      'StationName': stationName,
      'Abbreviation': abbreviation,
      'city': city,
    };
  }
}