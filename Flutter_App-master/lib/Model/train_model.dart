class Train {
  final int trainId;
  final String trainType;
  final String status;
  final String trainName;

  Train({
    required this.trainId,
    required this.trainType,
    required this.status,
    required this.trainName,
  });

  factory Train.fromJson(Map<String, dynamic> json) {
    return Train(
      trainId: json['Train_ID'] ?? 0,
      trainType: json['Train_Type'] ?? '',
      status: json['Status'] ?? '',
      trainName: json['Train_Name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Train_ID': trainId,
      'Train_Type': trainType,
      'Status': status,
      'Train_Name': trainName,
    };
  }
}