class Carriage {
  final int carriageID;
  final int trainID;
  final String classType;
  final int availableSeats;

  Carriage({
    required this.carriageID,
    required this.trainID,
    required this.classType,
    required this.availableSeats,
  });

  factory Carriage.fromJson(Map<String, dynamic> json) {
    return Carriage(
      carriageID: json['CarriageID'],
      trainID: json['Train_ID'],
      classType: json['Class_Type'],
      availableSeats: json['Available_Seats'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'CarriageID': carriageID,
      'Train_ID': trainID,
      'Class_Type': classType,
      'Available_Seats': availableSeats,
    };
  }
}